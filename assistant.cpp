#include "assistant.h"

#include <QCryptographicHash>
#include <QDebug>
#include <QDir>
#include <QFileInfo>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QRegularExpression>
#include <QSaveFile>
#include <QStandardPaths>

#ifdef VOLLA_ASSISTANT

#include <string.h>
#include <vector>

#include "agent_core.h"
#include "config.h"
#include "inference.h"
#include "states.h"
#include "laya.h"
#include "model_handler.h"

namespace {

llama_inference g_inference;
state_type g_state;
laya_context *laya_ctx = nullptr;
laya_model *decision_model = nullptr;

void releaseAssistant()
{
    free_ptr(&g_state);
    free_llama_inference(&g_inference);
    if (laya_ctx != nullptr) {
        laya_context_free(laya_ctx);
        laya_ctx = nullptr;
    }
    if (decision_model != nullptr) {
        laya_model_free(decision_model);
        decision_model = nullptr;
    }
}

int validUtf8PrefixLength(const char *text)
{
    if (text == nullptr)
        return 0;

    const unsigned char *bytes = reinterpret_cast<const unsigned char *>(text);
    int pos = 0;

    while (bytes[pos] != '\0') {
        const unsigned char c = bytes[pos];
        int len = 0;

        if (c <= 0x7F)
            len = 1;
        else if ((c >> 5) == 0x6)
            len = 2;
        else if ((c >> 4) == 0xE)
            len = 3;
        else if ((c >> 3) == 0x1E)
            len = 4;
        else
            break;

        for (int i = 1; i < len; ++i) {
            if ((bytes[pos + i] >> 6) != 0x2)
                return pos;
        }
        pos += len;
    }

    return pos;
}

QString toString(const char *text)
{
    return QString::fromUtf8(text, validUtf8PrefixLength(text));
}


QString stripThinking(const QString &text)
{
    QString answer = text;
    answer.remove(QRegularExpression(QStringLiteral("<think>.*?</think>"),
                                     QRegularExpression::DotMatchesEverythingOption));

    const int unterminated = answer.indexOf(QStringLiteral("<think>"));
    if (unterminated >= 0)
        answer.truncate(unterminated);

    return answer.trimmed();
}

void logSpeed(const inference_stats &stats, int threads)
{
    qDebug().nospace() << "Assistant | Prompt: " << stats.n_prompt << " tokens in "
                       << qRound(stats.prompt_ms) << " ms ("
                       << (stats.prompt_ms > 0 ? stats.n_prompt * 1000.0 / stats.prompt_ms : 0.0)
                       << " tok/s), answer: " << stats.n_generated << " tokens in "
                       << qRound(stats.generate_ms) << " ms ("
                       << (stats.generate_ms > 0 ? stats.n_generated * 1000.0 / stats.generate_ms : 0.0)
                       << " tok/s), " << threads << " threads";
}

void appendUserTurn(const QString &prompt, bool thinker)
{
    const QByteArray utf8 = prompt.toUtf8();

    g_state.messages = extend_messages(g_state.messages, "<|im_start|>user\n");
    if (g_state.messages == nullptr)
        return;

    g_state.messages = extend_messages(g_state.messages, utf8.constData());
    if (g_state.messages == nullptr)
        return;

    g_state.messages = extend_messages(g_state.messages,
                                       thinker
                                           ? "<|im_end|>\n<|im_start|>assistant\n"
                                           : "<|im_end|>\n<|im_start|>assistant\n<think>\n\n</think>\n\n");
}
void appendAssistantTurn()
{
    if (g_state.messages == nullptr)
        return;

    g_state.messages = extend_messages(g_state.messages, g_state.assistant_response);
    if (g_state.messages == nullptr)
        return;

    g_state.kv_applied_chars = strlen(g_state.messages);
    g_state.messages = extend_messages(g_state.messages, "<|im_end|>\n");
}

QString buildSystemPrompt(const QString &fixedPrompt, const QJsonObject &config)
{
    const QJsonObject pluginPrompts = config.value(QStringLiteral("plugin_prompts")).toObject();
    const QJsonArray available = config.value(QStringLiteral("available_plugins")).toArray();

    QStringList parts;
    for (const QJsonValue &key : available) {
        const QString part = pluginPrompts.value(key.toString()).toString().trimmed();
        if (!part.isEmpty())
            parts << part;
    }

    const QString startTag = QStringLiteral("<|im_start|>system");
    const QString endTag = QStringLiteral("<|im_end|>");

    QString body = fixedPrompt.trimmed();
    if (body.startsWith(startTag))
        body.remove(0, startTag.size());
    if (body.endsWith(endTag))
        body.chop(endTag.size());
    body = body.trimmed();

    if (!parts.isEmpty())
        body += QLatin1Char('\n') + parts.join(QLatin1Char('\n'));

    return startTag + QLatin1Char('\n') + body + endTag + QLatin1Char('\n');
}

// Hash the system prompt model path and n_ctx to get a unique cache file name.
QString cacheFileFor(const QString &cacheDir, const QString &systemPrompt,
                     const QString &modelPath, int nCtx)
{
    QCryptographicHash hash(QCryptographicHash::Sha1);
    hash.addData(systemPrompt.toUtf8());
    hash.addData(QByteArray("\n--model:") + modelPath.toUtf8());
    hash.addData(QByteArray("\n--n_ctx:") + QByteArray::number(nCtx));
    return cacheDir + QStringLiteral("/cache-")
           + QString::fromLatin1(hash.result().toHex().left(16)) + QStringLiteral(".bin");
}

// Delete kv-caches.
void removeStaleCaches(const QString &cacheDir, const QString &keepPath)
{
    QDir dir(cacheDir);
    const QStringList files = dir.entryList({QStringLiteral("cache-*.bin"), QStringLiteral("cache.bin")},
                                            QDir::Files);
    const QString keepName = QFileInfo(keepPath).fileName();
    for (const QString &name : files) {
        if (name != keepName && dir.remove(name))
            qDebug() << "Assistant | Removed stale kv-cache" << name;
    }
}

} // namespace

#endif // VOLLA_ASSISTANT

AssistantEngine::AssistantEngine(QObject *parent)
    : QObject(parent)
{
}

AssistantEngine::~AssistantEngine()
{
#ifdef VOLLA_ASSISTANT
    if (m_loaded)
        releaseAssistant();
#endif
}

void AssistantEngine::unload()
{
#ifdef VOLLA_ASSISTANT
    releaseAssistant();
#endif
    if (m_loaded) {
        m_loaded = false;
        emit unloaded();
    }
}

void AssistantEngine::load()
{
#ifndef VOLLA_ASSISTANT
    emit failed(tr("This build has no assistant"));
#else
    if (m_loaded)
        return;

    const QString cacheDir = QStandardPaths::writableLocation(QStandardPaths::CacheLocation)
                             + QStringLiteral("/assistant");

    // The launcher's SI config is managed by libmodel_handler (config/<app id>.json);
    // the config itself says where the shared models are.
    const char *configFile = mh_path(MH_FILE_CONFIG);
    const QString configPath = configFile != nullptr ? QString::fromUtf8(configFile) : QString();

    if (configPath.isEmpty() || !QFileInfo::exists(configPath)) {
        emit failed(tr("Assistant config is missing at %1").arg(configPath));
        return;
    }

    model_config config;
    if (config.load_config(configPath.toUtf8().constData()) != 0) {
        emit failed(tr("The assistant config could not be loaded"));
        return;
    }

    QString modelPath = QString::fromStdString(config.get_model_path());
    if (modelPath.isEmpty())
        modelPath = QString::fromUtf8(mh_path(MH_FILE_MODEL));

    QJsonObject configJson;
    {
        QFile file(configPath);
        if (file.open(QIODevice::ReadOnly))
            configJson = QJsonDocument::fromJson(file.readAll()).object();
    }
    QString layaModelPath = configJson.value(QStringLiteral("laya_model_path")).toString();
    if (layaModelPath.isEmpty())
        layaModelPath = QString::fromUtf8(mh_path(MH_FILE_LAYA));

    if (!QFileInfo::exists(modelPath)) {
        emit failed(tr("Assistant model is missing at %1").arg(modelPath));
        return;
    }

    if (!QFileInfo::exists(layaModelPath)) {
        emit failed(tr("laya model is missing at %1").arg(layaModelPath));
        return;
    }
    
    QDir().mkpath(cacheDir);

    const QString systemPrompt = buildSystemPrompt(QString::fromStdString(config.get_system_prompt()),
                                                   configJson);
    const QString cachePath = cacheFileFor(cacheDir, systemPrompt, modelPath, config.get_n_ctx());
    removeStaleCaches(cacheDir, cachePath);

    const QByteArray modelUtf8 = modelPath.toUtf8();
    const QByteArray cacheUtf8 = cachePath.toUtf8();
    const QByteArray systemPromptUtf8 = systemPrompt.toUtf8();

    memset(&g_inference, 0, sizeof(llama_inference));
    memset(&g_state, 0, sizeof(state_type));

    m_isThinker = config.is_thinker();
    qDebug() << "Assistant | Config" << configPath << "is_thinker:" << m_isThinker
             << "(false = empty <think></think> block, thinking disabled)";

    qDebug() << "Assistant | System prompt:" << systemPrompt;
    init_default_state(&g_state, systemPromptUtf8.constData());
    load_backend();

    g_inference.n_threads = config.get_n_threads();
    g_inference.n_batch = config.get_n_batch();
    g_inference.n_ctx = config.get_n_ctx();

    qDebug() << "Assistant | Loading model" << modelPath;

    if (load_model(modelUtf8.constData(), &g_inference) != 0) {
        releaseAssistant();
        emit failed(tr("The assistant model could not be loaded"));
        return;
    }
    if (get_vocab(&g_inference) != 0) {
        releaseAssistant();
        emit failed(tr("The assistant vocabulary could not be read"));
        return;
    }
    if (create_ctx(&g_inference) != 0) {
        releaseAssistant();
        emit failed(tr("The assistant context could not be created"));
        return;
    }
    if (set_sampler(&g_inference) != 0) {
        releaseAssistant();
        emit failed(tr("The assistant sampler could not be created"));
        return;
    }

    if (QFileInfo::exists(cachePath) && load_memory(cacheUtf8.constData(), &g_inference) == 0) {
        qDebug() << "Assistant | Reused the kv-cache at" << cachePath;
    } else {
        if (allocate_prompt(&g_inference, &g_state) != 0 || digest_prompt(&g_inference) != 0) {
            releaseAssistant();
            emit failed(tr("The assistant prompt could not be prepared"));
            return;
        }
        if (save_memory(cacheUtf8.constData(), &g_inference) != 0)
            qDebug() << "Assistant | Could not save the kv-cache (non-fatal)";
    }

    g_state.kv_applied_chars = g_state.messages != nullptr ? strlen(g_state.messages) : 0;

    // Load laya model
    decision_model = laya_model_load(layaModelPath.toUtf8().constData());
    if (decision_model == nullptr) {
        releaseAssistant();
        emit failed(tr("The laya model could not be loaded"));
        return;
    }
    laya_ctx = laya_context_new(decision_model, laya_context_default_params());
    if (laya_ctx == nullptr) {
        releaseAssistant();
        emit failed(tr("The laya context could not be created"));
        return;
    }
    
    m_loaded = true;

    qDebug() << "Assistant | Ready," << g_state.kv_applied_chars << "prompt chars digested";
    emit loaded();
#endif
}

struct CStringArray
{
    std::vector<QByteArray> bytes;
    std::vector<const char *> pointers;

    const char **data() { return pointers.data(); }
};

CStringArray convertToCArray(const QStringList &strings)
{
    CStringArray array;
    array.bytes.reserve(strings.size());
    array.pointers.reserve(strings.size());

    for (const QString &str : strings) {
        array.bytes.push_back(str.toUtf8());
        array.pointers.push_back(array.bytes.back().constData());
    }

    return array;
}


void AssistantEngine::decide(const QString &prompt, const QStringList & keys, const QStringList & desc,
                             const QString & rule, qint16 nOptions)
{
#ifndef VOLLA_ASSISTANT
    Q_UNUSED(prompt)
    emit failed(tr("This build has no assistant"));
#else
    if (!m_loaded || laya_ctx == nullptr) {
        emit failed(tr("The assistant is not available"));
        return;
    }
    CStringArray CArrKeys = convertToCArray(keys);
    CStringArray CArrDesc = convertToCArray(desc);


    const QByteArray ruleUtf8 = rule.toUtf8();
    const laya_question q = {LAYA_QTYPE_CHOICE, ruleUtf8.constData(), CArrKeys.data(), CArrDesc.data(), nOptions};
    float probs[nOptions];
    laya_answer ans = {};

    const QByteArray utf8 = prompt.toUtf8();
    if (laya_run_inference(laya_ctx, utf8.constData(), &q, probs, nullptr, &ans) != 0
        || ans.best < 0 || ans.best >= nOptions) {
        emit failed(tr("The assistant could not decide"));
        return;
    }

    QVariantList probList;
    for (int i = 0; i < nOptions; ++i)
        probList.append(double(probs[i]));

    QVariantMap result;
    result.insert(QStringLiteral("prompt"), prompt);
    result.insert(QStringLiteral("key"), keys.at(ans.best));
    result.insert(QStringLiteral("best"), ans.best);
    result.insert(QStringLiteral("value"), double(ans.value));
    result.insert(QStringLiteral("confidence"), double(ans.confidence));
    result.insert(QStringLiteral("actProbability"), double(ans.act_probability));
    result.insert(QStringLiteral("temperature"), double(ans.temperature));
    result.insert(QStringLiteral("nOptions"), ans.n_options);
    result.insert(QStringLiteral("nTokens"), ans.n_tokens);
    result.insert(QStringLiteral("probs"), probList);

    qDebug() << "Assistant | Decided" << result;
    emit decided(result);
#endif
}

void AssistantEngine::query(const QString &prompt)
{
#ifndef VOLLA_ASSISTANT
    Q_UNUSED(prompt)
    emit failed(tr("This build has no assistant"));
#else
    if (!m_loaded) {
        emit failed(tr("The assistant is not available"));
        return;
    }

    appendUserTurn(prompt, m_isThinker);
    if (g_state.messages == nullptr) {
        unload();
        emit failed(tr("The assistant prompt could not be prepared"));
        return;
    }

    if (allocate_prompt(&g_inference, &g_state) != 0) {
        unload();
        emit failed(tr("The assistant prompt could not be prepared"));
        return;
    }

    qDebug().noquote() << "Assistant | New prompt tokens for:"
                       << QString::fromUtf8(g_state.messages + g_state.kv_applied_chars);
    qDebug() << "Assistant | Running inference";

    struct StreamContext {
        AssistantEngine *engine;
        QString lastPartial;
    } stream{this, QString()};

    const auto onText = [](const char *text, size_t len, void *userData) -> int {
        auto *stream = static_cast<StreamContext *>(userData);
        const QString partial = stripThinking(QString::fromUtf8(text, static_cast<int>(len)));
        if (partial != stream->lastPartial) {
            stream->lastPartial = partial;
            emit stream->engine->partial(partial);
        }
        return 0;
    };

    inference_stats stats;
    const int res = run_inference_callback(&g_inference, &g_state, onText, &stream, &stats);
    logSpeed(stats, g_inference.n_threads);

    if (res != 0) {
        unload();
        emit failed(tr("The assistant failed to answer"));
        return;
    }

    appendAssistantTurn();

    qDebug().noquote() << "Assistant | Raw answer:" << toString(g_state.assistant_response);
    const QString answer = stripThinking(toString(g_state.assistant_response));

    if (is_agent_called(answer.toStdString())) {
        const QString agentId = QString::fromStdString(extract_agent_id(answer.toStdString()));
        qDebug() << "Assistant | The model requested agent" << agentId;
        emit failed(tr("Agent '%1' is not available yet").arg(agentId));
        return;
    }

    emit answered(answer);
#endif
}

Assistant::Assistant(QObject *parent)
    : QObject(parent)
    , m_engine(new AssistantEngine)
{
    m_engine->moveToThread(&m_thread);

    connect(&m_thread, &QThread::finished, m_engine, &QObject::deleteLater);
    connect(this, &Assistant::loadRequested, m_engine, &AssistantEngine::load);
    connect(this, &Assistant::queryRequested, m_engine, &AssistantEngine::query);
    connect(this, &Assistant::decideRequested, m_engine, &AssistantEngine::decide);

    connect(m_engine, &AssistantEngine::loaded, this, [this]() {
        m_ready = true;
        emit readyChanged();
    });
    connect(m_engine, &AssistantEngine::unloaded, this, [this]() {
        m_startRequested = false;
        if (m_ready) {
            m_ready = false;
            emit readyChanged();
        }
    });
    connect(m_engine, &AssistantEngine::failed, this, [this](const QString &message) {
        qWarning() << "Assistant |" << message;
        if (!m_ready)
            m_startRequested = false;
        emit error(message);
    });
    connect(m_engine, &AssistantEngine::partial, this, &Assistant::partialResponse);
    connect(m_engine, &AssistantEngine::answered, this, &Assistant::response);
    connect(m_engine, &AssistantEngine::decided, this, &Assistant::decision);
    connect(this, &Assistant::unloadRequested, m_engine, &AssistantEngine::unload);

    m_thread.start();
}

Assistant::~Assistant()
{
    m_thread.quit();
    m_thread.wait();
}

QString Assistant::configUrl() const
{
#ifdef VOLLA_ASSISTANT
    return QUrl::fromLocalFile(QString::fromUtf8(mh_path(MH_FILE_CONFIG))).toString();
#else
    return QString();
#endif
}

void Assistant::release()
{
    qDebug() << "Assistant | Release requested";
    emit unloadRequested();
}
bool Assistant::writeConfig(const QString &json)
{
#ifdef VOLLA_ASSISTANT
    QJsonParseError parseError;
    const QJsonDocument doc = QJsonDocument::fromJson(json.toUtf8(), &parseError);
    if (parseError.error != QJsonParseError::NoError || !doc.isObject()) {
        qWarning() << "Assistant | Refusing to write invalid config:" << parseError.errorString();
        return false;
    }

    const QString path = QString::fromUtf8(mh_path(MH_FILE_CONFIG));
    if (path.isEmpty())
        return false;

    QSaveFile file(path);
    if (!file.open(QIODevice::WriteOnly)) {
        qWarning() << "Assistant | Could not open config" << path << file.errorString();
        return false;
    }
    file.write(doc.toJson(QJsonDocument::Indented));
    if (!file.commit()) {
        qWarning() << "Assistant | Could not write config" << path << file.errorString();
        return false;
    }
    qDebug() << "Assistant | Config written to" << path;
    return true;
#else
    Q_UNUSED(json)
    return false;
#endif
}

bool Assistant::available() const
{
#ifdef VOLLA_ASSISTANT
    return true;
#else
    return false;
#endif
}

void Assistant::init()
{
    if (m_startRequested)
        return;
    m_startRequested = true;

    qDebug() << "Assistant | Init requested";
    emit loadRequested();
}

void Assistant::ask(const QString &prompt)
{
    if (prompt.trimmed().isEmpty())
        return;

    qDebug() << "Assistant | Ask:" << prompt;
    emit queryRequested(prompt);
}

void Assistant::decide(const QString &prompt, const QStringList & keys, const QStringList & desc,
                       const QString & rule, qint16 nOptions)
{
    if (prompt.trimmed().isEmpty())
        return;

    qDebug() << "Assistant | Decide:" << prompt;
    emit decideRequested(prompt, keys, desc, rule, nOptions);
}

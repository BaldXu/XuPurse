package com.xupurse.xupurse.auto

import android.content.Context
import org.json.JSONArray

/**
 * 识屏记账的页面判定规则（无障碍采集与 ROOT 采集共用）。
 *
 * 两条采集通道只负责「把页面文字如实读出来」，像不像交易、要不要生成候选
 * 全看这里——规则只有一份，避免无障碍和 ROOT 两套口径慢慢漂移。
 */
object AutoCaptureRules {

    /** 节点树遍历上限：微信聊天页这类超大树的成本必须可控。 */
    const val MAX_NODES = 300
    const val MAX_DEPTH = 12

    /**
     * 自动监听范围：支付应用 + 主流电商 / 本地生活应用。
     * 名单与 Dart 侧 `kAutoCaptureTargets` 保持一致。
     */
    val MONITOR_PACKAGES = setOf(
        "com.tencent.mm", // 微信
        "com.eg.android.AlipayGphone", // 支付宝
        "com.sankuai.meituan", // 美团
        "com.sankuai.meituan.takeoutnew", // 美团外卖
        "com.taobao.taobao", // 淘宝
        "com.jingdong.app.mall", // 京东
        "com.xunmeng.pinduoduo", // 拼多多
        "com.ss.android.ugc.aweme", // 抖音
        "com.taobao.idlefish", // 闲鱼
        "com.xingin.xhs", // 小红书
        "me.ele", // 饿了么
    )

    /**
     * 结果页/详情页的「强」特征：出现即基本可认定是交易页。
     *
     * 与「弱特征」分开的原因（2026-12-11 真机取证）：支付宝的
     * 「资金往来记录」聊天页里会出现「刘全转账给你」「¥1580.00」，
     * 只按「转账给」这种弱词判定会把聊天页当支付页，识别出一堆假账单。
     */
    val STRONG_KEYWORDS = listOf(
        "支付成功", "付款成功", "交易成功", "支付完成", "已支付", "付款金额",
        "收款成功", "收款到账", "转账成功", "收到转账",
        "退款成功", "已退款", "原路退回",
        "还款成功", "缴费成功", "充值成功", "提现成功", "扣款成功",
        "交易详情", "账单详情", "订单详情", "付款详情", "交易单号", "订单号",
        "订单编号",
    )

    /**
     * 聊天 / 会话页排除特征：命中 2 条以上直接判 `chat_page`。
     *
     * 支付宝的转账聊天页是自动记账最大的假阳性来源：页面里有金额、
     * 有「转账」字样，但那是历史消息，不是一笔新交易。
     */
    val CHAT_NOISE = listOf(
        "发送消息", "聊天设置", "资金往来记录", "灵感回复", "回个话",
        "表情", "语音", "通讯录", "消息列表", "加为好友", "聊天记录",
    )

    /** 金额形态：带币种符号，或「数字 + 元」。 */
    val AMOUNT_RE = Regex("[¥￥]\\s*\\d[\\d,]*(?:\\.\\d{1,2})?|\\d[\\d,]*(?:\\.\\d{1,2})?\\s*元")

    /** 带符号金额：账单详情页的主金额常常是不带 ¥ 的「-25.00」「+1,580.00」。 */
    val SIGNED_AMOUNT_RE = Regex("^[+\\-−＋－]\\s*[¥￥]?\\s*\\d[\\d,]*(?:\\.\\d{1,2})?$")

    /** 单号标签（出现即认为值得采集，即使金额没读出来）。 */
    val TXID_HINT_RE = Regex("(交易单号|订单编号|订单号|商户单号|流水号)")

    /** 整屏独立金额节点（`¥ 0.01` / `12.34`）：个人收款结果页只有这种形态。 */
    val STANDALONE_AMOUNT_RE = Regex("^[¥￥]\\s*\\d[\\d,]*(?:\\.\\d{1,2})?$")

    /** 结果页底部的按钮文案（配合独立金额一起判定）。 */
    val RESULT_BUTTON_TEXTS = setOf("完成", "返回", "返回首页", "查看账单", "账单详情", "查看详情")

    /** 个人收款/转账的对方昵称形态，如「小号（**鑫）」。 */
    val PERSONAL_NAME_RE = Regex("[（(]\\*{2}")

    /** 学习模板的锚点索引：包名 → 锚点文案列表（由 Dart 侧下发并持久化）。 */
    @Volatile
    private var templateAnchors: Map<String, List<String>> = emptyMap()

    /** 读取最新模板锚点（配置变更 / 服务启动时调用）。 */
    fun reloadTemplateAnchors(context: Context) {
        val raw = AutoCaptureStore.templateAnchors(context)
        if (raw.isBlank()) {
            templateAnchors = emptyMap()
            return
        }
        templateAnchors = try {
            val arr = JSONArray(raw)
            val map = HashMap<String, List<String>>()
            for (i in 0 until arr.length()) {
                val obj = arr.optJSONObject(i) ?: continue
                val pkg = obj.optString("p").trim()
                if (pkg.isEmpty()) continue
                val anchorsArr = obj.optJSONArray("a") ?: continue
                val anchors = ArrayList<String>()
                for (j in 0 until anchorsArr.length()) {
                    val s = anchorsArr.optString(j).trim()
                    if (s.isNotEmpty()) anchors.add(s)
                }
                if (anchors.isNotEmpty()) map[pkg] = anchors
            }
            map
        } catch (_: Throwable) {
            emptyMap()
        }
    }

    /** 当前页面是否命中某个学习模板的锚点（命中一半以上）。 */
    fun templateMatches(pkg: String, texts: Collection<String>): Boolean {
        val anchors = templateAnchors[pkg] ?: return false
        if (anchors.isEmpty()) return false
        val normalized = texts.map { it.replace(Regex("\\s+"), "").lowercase() }
        var hits = 0
        for (anchor in anchors) {
            val needle = anchor.replace(Regex("\\s+"), "").lowercase()
            if (needle.isNotEmpty() && normalized.any { it.contains(needle) }) hits++
        }
        return hits >= maxOf(1, (anchors.size + 1) / 2)
    }

    class Verdict(val looksLikeTransaction: Boolean, val reason: String)

    /**
     * 廉价判定：必须同时出现「强支付特征」与「金额/单号」，才认为值得生成候选。
     *
     * 宁缺勿滥：聊天页里出现「¥」或「转账给」不生成（真机实测支付宝
     * 资金往来聊天页会连出 4 条假账单）；纯详情页没有金额也不生成。
     */
    fun classify(pkg: String, texts: Collection<String>): Verdict {
        // 用户教出来的模板：锚点命中即放行，不受通用关键词 / 列表页规则限制。
        if (templateMatches(pkg, texts)) return Verdict(true, "ok_template")
        var hasStrong = false
        var chatNoise = 0
        var hasAmount = false
        var hasStandaloneAmount = false
        var standaloneAmounts = 0
        var hasTxId = false
        var hasResultButton = false
        var hasPersonalName = false
        for (text in texts) {
            if (!hasStrong) {
                for (k in STRONG_KEYWORDS) {
                    if (text.contains(k)) {
                        hasStrong = true
                        break
                    }
                }
            }
            if (chatNoise < 2) {
                for (k in CHAT_NOISE) {
                    if (text.contains(k)) {
                        chatNoise++
                        break
                    }
                }
            }
            if (!hasAmount && AMOUNT_RE.containsMatchIn(text)) hasAmount = true
            if (!hasStandaloneAmount) {
                val trimmed = text.trim()
                if (STANDALONE_AMOUNT_RE.matches(trimmed) ||
                    SIGNED_AMOUNT_RE.matches(trimmed)
                ) {
                    hasStandaloneAmount = true
                }
            }
            val trimmedText = text.trim()
            if (STANDALONE_AMOUNT_RE.matches(trimmedText) ||
                SIGNED_AMOUNT_RE.matches(trimmedText)
            ) {
                standaloneAmounts++
            }
            if (!hasAmount && SIGNED_AMOUNT_RE.matches(text.trim())) hasAmount = true
            if (!hasTxId && TXID_HINT_RE.containsMatchIn(text)) hasTxId = true
            if (!hasResultButton && text.trim() in RESULT_BUTTON_TEXTS) hasResultButton = true
            if (!hasPersonalName && PERSONAL_NAME_RE.containsMatchIn(text)) hasPersonalName = true
        }
        // 聊天/会话页先排除：它的转账气泡里既有金额也有「转账给」。
        if (chatNoise >= 2) return Verdict(false, "chat_page")
        // 列表页（账单/消息列表）：整屏多个独立金额，是翻阅历史而不是一笔新交易。
        // 但带单号标签的订单详情页常有多个商品金额，不能按列表页丢掉。
        if (standaloneAmounts >= 3 && !hasTxId) return Verdict(false, "list_page")
        return when {
            hasStrong && (hasAmount || hasTxId) -> Verdict(true, "ok")
            // 个人收款/转账结果页：微信这类页面**没有任何「支付成功」字样**，
            // 只有「昵称（**X） + 整屏独立金额 + 完成按钮」。用组合特征认它，
            // 单看关键词会把这类最常见的场景漏掉（真机实测踩到）。
            hasStandaloneAmount && hasResultButton ->
                Verdict(true, "ok_result_page")
            // 有些结果页不暴露底部按钮节点，但能读到对方昵称与独立金额。
            hasStandaloneAmount && hasPersonalName ->
                Verdict(true, "ok_result_page")
            // 强特征有了但金额没读出来：金额可能后加载，交给重试。
            hasStrong -> Verdict(false, "no_amount_no_txid")
            !hasAmount && !hasTxId -> Verdict(false, "no_amount_no_txid")
            else -> Verdict(false, "no_payment_keyword")
        }
    }

    /** 内容变化事件自带的文本里是否已出现支付特征（金额刷新场景）。 */
    fun textsLookRelevant(pkg: String, texts: Collection<String>): Boolean {
        try {
            if (templateMatches(pkg, texts)) return true
            for (s in texts) {
                for (k in STRONG_KEYWORDS) if (s.contains(k)) return true
                // 电商订单页的金额标签（实付款等）常在标题前先刷出来。
                if (s.contains("实付款") || s.contains("实付金额")) return true
                // 结果页有时先刷出金额、关键词在后面的节点里；金额形态也当作线索，
                // 否则「内容变化 + 没有关键词」的页面会永远不触发会话。
                if (AMOUNT_RE.containsMatchIn(s)) return true
                val trimmed = s.trim()
                if (STANDALONE_AMOUNT_RE.matches(trimmed)) return true
                if (SIGNED_AMOUNT_RE.matches(trimmed)) return true
                if (TXID_HINT_RE.containsMatchIn(s)) return true
            }
        } catch (_: Throwable) {
            return false
        }
        return false
    }

    private val labelCache = HashMap<String, String>()

    /** 应用名缓存（包名 → 展示名）；两条采集通道共用。 */
    @Synchronized
    fun appLabel(context: Context, pkg: String): String {
        labelCache[pkg]?.let { return it }
        val label = try {
            val pm = context.packageManager
            val info = pm.getApplicationInfo(pkg, 0)
            pm.getApplicationLabel(info).toString()
        } catch (_: Throwable) {
            pkg
        }
        labelCache[pkg] = label
        return label
    }
}

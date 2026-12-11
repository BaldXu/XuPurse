# 品牌图标素材来源

`assets/brand_icons/` 下的 SVG 全部来自公开图标库，按品牌名直接引用；重新抓取见
`tool/fetch_brand_icons.ps1`。

**商标说明**：图标中的图形与名称为各公司商标，仅用于标识对应品牌/商户
（指示性使用），不代表任何形式的官方授权或关联。

## 来源分布

| 集合 | 授权 | 用途 | 文件 |
|---|---|---|---|
| **theSVG Color**（thesvg.org / glincker） | MIT | 彩色品牌 logo（自带品牌色） | alipay、wechat、taobao、meituan、mixue、starbucks、kfc、mcdonalds、bilibili、netease_music、kuaishou、netflix、spotify、steam、zhihu、xiaohongshu、doubao、kimi、claude、deepseek、gemini、openai、visa、huawei、xiaomi、paypal |
| **selfh.st/icons** | CC BY 4.0 | 彩色 logo 补充 | mastercard |
| **SVG Logos**（gilbarbara/logos） | CC0 1.0 | 彩色 logo 补充 | unionpay |
| **Arcticons** | **CC BY-SA 4.0** | 单色线稿（染白铺在品牌色底上） | icbc、abc、boc、ccb、cmb、shengjing_bank、pinduoduo、dianping、luckin、burgerking、ikea、didi、baidu_map、ctrip、iqiyi、youku、qqmusic、apple、china_mobile、china_unicom、china_telecom |

**Arcticons 是 CC BY-SA 4.0（带署名 + 相同方式共享）**：这里只做「按原样打包 +
染白」使用，未修改图形本身（仅把描边加粗到 2 以便小尺寸可读，属技术性调整）；
若将来要完全规避 ShareAlike，把这 20 个换成自绘或商业授权素材即可，注册表不用动。

## 没有资源文件的品牌（文字标）

各大银行/券商多数没有可公开使用的彩色 logo，注册表里用 `mark`（品牌色底 + 白色短名）
渲染，**不引用任何第三方素材**：交行、浦发、中信、民生、兴业、光大、平安、邮储、
广发、华夏，以及同花顺、中信证券、东方财富、华泰、国泰君安、招商证券、广发证券、
平安证券、银河、海通、申万、中金、富途、雪球、京东、闲鱼、天猫、唯品会、饿了么、
盒马、海底捞、高德、12306、飞猪、哈啰、腾讯视频、抖音等。

想给其中某个品牌换成真 logo：丢一个 `<id>.svg` 进本目录，把注册表里那一条的
`mark:`/`tileColor:` 删掉即可。

import '../brand/brand_registry.dart';
import 'icons.dart';

/// 图标分组（图标选择器用；只影响展示，不影响存库值）。
enum IconGroup {
  food('餐饮'),
  transport('交通'),
  shopping('购物'),
  home('居家'),
  fun('娱乐'),
  health('健康'),
  study('学习'),
  social('人情'),
  money('收支'),
  other('其他');

  const IconGroup(this.label);

  final String label;
}

/// 语义图标的展示元数据：中文名 + 分组 + 检索关键词。
class IconMeta {
  const IconMeta(
    this.name,
    this.label,
    this.group, {
    this.keywords = const [],
  });

  final String name;
  final String label;
  final IconGroup group;
  final List<String> keywords;

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    if (label.toLowerCase().contains(q)) return true;
    if (name.contains(q)) return true;
    for (final k in keywords) {
      if (k.toLowerCase().contains(q)) return true;
    }
    return false;
  }
}

/// 全部内置图标的元数据（必须覆盖 [iconRegistry] 的所有 key）。
const List<IconMeta> iconCatalog = [
  // 餐饮
  IconMeta('restaurant', '餐厅', IconGroup.food, keywords: ['吃饭', '美食', '餐饮', 'canyin']),
  IconMeta('local_cafe', '咖啡', IconGroup.food, keywords: ['coffee', 'kafei', '奶茶']),
  IconMeta('dinner_dining', '晚餐', IconGroup.food, keywords: ['晚饭', '夜宵']),
  IconMeta('bakery_dining', '烘焙', IconGroup.food, keywords: ['面包', '蛋糕', '甜品']),
  IconMeta('lunch_dining', '午餐', IconGroup.food, keywords: ['午饭', '外卖']),
  IconMeta('ramen_dining', '拉面', IconGroup.food, keywords: ['面', '面条', '快餐']),
  IconMeta('local_bar', '酒吧', IconGroup.food, keywords: ['喝酒', '酒水']),
  IconMeta('cookie', '零食', IconGroup.food, keywords: ['饼干', '小吃']),
  IconMeta('set_meal', '套餐', IconGroup.food, keywords: ['便当', '盒饭']),
  IconMeta('table_restaurant', '餐桌', IconGroup.food, keywords: ['聚餐']),
  IconMeta('grass', '蔬菜', IconGroup.food, keywords: ['菜', '水果', '生鲜']),
  IconMeta('flatware', '餐具', IconGroup.food, keywords: ['刀叉']),
  IconMeta('local_drink', '饮料', IconGroup.food, keywords: ['水', '饮品', '奶茶']),

  // 交通
  IconMeta('commute', '通勤', IconGroup.transport, keywords: ['交通', '出行', '上班', '地铁']),
  IconMeta('pedal_bike', '自行车', IconGroup.transport, keywords: ['单车', '骑行']),
  IconMeta('local_taxi', '打车', IconGroup.transport, keywords: ['出租', '网约车']),
  IconMeta('directions_bus', '公交', IconGroup.transport, keywords: ['巴士']),
  IconMeta('local_parking', '停车', IconGroup.transport, keywords: ['车位']),
  IconMeta('local_gas_station', '加油', IconGroup.transport, keywords: ['油费', '油卡']),
  IconMeta('train', '火车', IconGroup.transport, keywords: ['高铁', '铁路']),
  IconMeta('flight', '机票', IconGroup.transport, keywords: ['飞机', '航班']),
  IconMeta('garage', '车库', IconGroup.transport, keywords: ['停车']),

  // 购物
  IconMeta('shopping_cart', '购物', IconGroup.shopping, keywords: ['超市', '网购', 'shopping']),
  IconMeta('checkroom', '服饰', IconGroup.shopping, keywords: ['衣服', '服装', '鞋']),
  IconMeta('face_retouching_natural', '美妆', IconGroup.shopping, keywords: ['化妆', '护肤']),
  IconMeta('watch', '手表', IconGroup.shopping, keywords: ['腕表']),
  IconMeta('phone_iphone', '手机', IconGroup.shopping, keywords: ['数码', '苹果']),
  IconMeta('smartphone', '手机', IconGroup.shopping, keywords: ['数码', '安卓']),
  IconMeta('inventory_2', '物品', IconGroup.shopping, keywords: ['杂物', '日用品']),
  IconMeta('store', '商店', IconGroup.shopping, keywords: ['便利店', '超市']),

  // 居家
  IconMeta('home', '家居', IconGroup.home, keywords: ['家', '房租', '住房']),
  IconMeta('cottage', '别墅', IconGroup.home, keywords: ['房子', '房租']),
  IconMeta('house_siding', '住宅', IconGroup.home, keywords: ['房贷', '住房']),
  IconMeta('apartment', '公寓', IconGroup.home, keywords: ['房租', '租房']),
  IconMeta('blender', '榨汁机', IconGroup.home, keywords: ['厨房', '家电']),
  IconMeta('child_care', '育儿', IconGroup.home, keywords: ['孩子', '宝宝', '奶粉']),
  IconMeta('cleaning_services', '保洁', IconGroup.home, keywords: ['打扫', '家政']),
  IconMeta('construction', '装修', IconGroup.home, keywords: ['施工']),
  IconMeta('format_paint', '刷漆', IconGroup.home, keywords: ['装修', '涂料']),
  IconMeta('smart_toy', '智能设备', IconGroup.home, keywords: ['智能家居']),
  IconMeta('bolt', '电费', IconGroup.home, keywords: ['电', '电费']),
  IconMeta('water_drop', '水费', IconGroup.home, keywords: ['水', '水费']),
  IconMeta('local_fire_department', '燃气', IconGroup.home, keywords: ['煤气', '天然气']),
  IconMeta('inventory', '库存', IconGroup.home, keywords: ['物品', '囤货']),
  IconMeta('pets', '宠物', IconGroup.home, keywords: ['猫', '狗', '猫粮']),
  IconMeta('build', '维修', IconGroup.home, keywords: ['修理', '工具']),

  // 娱乐
  IconMeta('sports_esports', '游戏', IconGroup.fun, keywords: ['电竞', 'steam']),
  IconMeta('mic', 'K歌', IconGroup.fun, keywords: ['唱歌', '麦克风']),
  IconMeta('casino', '娱乐', IconGroup.fun, keywords: ['棋牌', '彩票']),
  IconMeta('theater_comedy', '演出', IconGroup.fun, keywords: ['电影', '话剧', '演唱会']),
  IconMeta('travel_luggage_and_bags', '旅行', IconGroup.fun, keywords: ['旅游', '行李']),
  IconMeta('vpn_key', '订阅', IconGroup.fun, keywords: ['会员', '钥匙', '软件']),

  // 健康
  IconMeta('directions_run', '运动', IconGroup.health, keywords: ['跑步', '健身']),
  IconMeta('fitness_center', '健身', IconGroup.health, keywords: ['健身房', '锻炼']),
  IconMeta('spa', 'SPA', IconGroup.health, keywords: ['按摩', '美容']),
  IconMeta('local_hospital', '医院', IconGroup.health, keywords: ['看病', '医疗']),
  IconMeta('local_pharmacy', '药店', IconGroup.health, keywords: ['买药', '药房']),
  IconMeta('medication', '药物', IconGroup.health, keywords: ['药', '吃药']),
  IconMeta('monitor_heart', '体检', IconGroup.health, keywords: ['心率', '健康检查']),
  IconMeta('content_cut', '理发', IconGroup.health, keywords: ['剪发', '美发']),

  // 学习
  IconMeta('school', '学校', IconGroup.study, keywords: ['学费', '上学']),
  IconMeta('history_edu', '历史', IconGroup.study, keywords: ['课程', '历史']),
  IconMeta('menu_book', '书籍', IconGroup.study, keywords: ['买书', '读书']),
  IconMeta('checklist', '清单', IconGroup.study, keywords: ['待办', '计划']),

  // 人情
  IconMeta('celebration', '庆祝', IconGroup.social, keywords: ['生日', '聚会', '礼物']),
  IconMeta('elderly', '长辈', IconGroup.social, keywords: ['父母', '孝敬', '老人']),
  IconMeta('front_hand', '举手', IconGroup.social, keywords: ['人情', '红包']),
  IconMeta('card_giftcard', '礼品卡', IconGroup.social, keywords: ['礼物', '送礼', '购物卡']),
  IconMeta('volunteer_activism', '公益', IconGroup.social, keywords: ['捐赠', '捐款']),

  // 收支
  IconMeta('account_balance', '银行', IconGroup.money, keywords: ['存款', '银行']),
  IconMeta('account_balance_wallet', '钱包', IconGroup.money, keywords: ['现金', '零钱']),
  IconMeta('payments', '支付', IconGroup.money, keywords: ['付款', '转账']),
  IconMeta('credit_card', '信用卡', IconGroup.money, keywords: ['刷卡', '还款']),
  IconMeta('savings', '储蓄', IconGroup.money, keywords: ['存钱', '定期']),
  IconMeta('monetization_on', '资金', IconGroup.money, keywords: ['钱', '收入']),
  IconMeta('north_east', '转出', IconGroup.money, keywords: ['支出', '转出']),
  IconMeta('south_west', '转入', IconGroup.money, keywords: ['收入', '转入']),
  IconMeta('balance', '余额', IconGroup.money, keywords: ['结余', '对账']),
  IconMeta('assignment_return', '退款', IconGroup.money, keywords: ['退货', '返还']),
  IconMeta('swap_horiz', '换汇', IconGroup.money, keywords: ['兑换', '汇率']),
  IconMeta('redeem', '兑换', IconGroup.money, keywords: ['优惠券', '兑换']),

  // 其他
  IconMeta('chat', '聊天', IconGroup.other, keywords: ['通讯', '话费']),
  IconMeta('bookmark', '书签', IconGroup.other, keywords: ['其他', '默认']),
  IconMeta('error_outline', '其他', IconGroup.other, keywords: ['其它']),
  IconMeta('query_stats', '数据', IconGroup.other, keywords: ['统计']),
  IconMeta('work', '工作', IconGroup.other, keywords: ['办公', '上班']),
  IconMeta('work_history', '工作经历', IconGroup.other, keywords: ['简历', '职业']),
];

final Map<String, IconMeta> iconMetaByName = {
  for (final meta in iconCatalog) meta.name: meta,
};

IconMeta? iconMetaOf(String? name) =>
    name == null ? null : iconMetaByName[name];

/// 展示用中文名（兼容品牌图标与 `custom:<id>` 自定义图标）。
String categoryIconLabel(String? icon) {
  if (icon == null || icon.isEmpty) return '默认图标';
  if (icon.startsWith(kCustomIconPrefix)) return '自定义图标';
  final brand = brandIconOf(icon);
  if (brand != null) return brand.label;
  return iconMetaByName[icon]?.label ?? '图标';
}

/// 按关键词搜索内置图标。
List<IconMeta> searchIconCatalog(String query) {
  final q = query.trim();
  if (q.isEmpty) return iconCatalog;
  return iconCatalog.where((m) => m.matches(q)).toList(growable: false);
}

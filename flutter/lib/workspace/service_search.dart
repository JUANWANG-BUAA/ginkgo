import 'package:flutter/cupertino.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/workspace/workspace_types.dart';
import 'package:ginkgo_mirror/widgets/school_links.dart';

enum ServiceArea {
  daily('日常事务', '日常'),
  academic('学业', '学业'),
  spaces('空间与借阅', '空间'),
  campus('校园生活', '校园'),
  information('资讯与就业', '资讯'),
  support('健康／网络／办事', '支持');

  const ServiceArea(this.label, this.shortLabel);
  final String label;
  final String shortLabel;
}

/// Metadata refers to the existing navigation destination, not a second page factory.
class ServiceDescriptor {
  const ServiceDescriptor({
    this.destination,
    this.officialId,
    this.officialTitle,
    required this.area,
    required this.aliases,
    required this.description,
    required this.sensitivity,
    required this.cachePolicy,
  });
  final WorkspaceDestination? destination;
  final String? officialId, officialTitle;
  String get id => destination?.id ?? officialId!;
  String get title => destination?.title ?? officialTitle!;
  IconData get icon => destination?.icon ?? CupertinoIcons.globe;
  final ServiceArea area;
  final List<String> aliases;
  final String description, sensitivity, cachePolicy;
  bool matches(String query) {
    final needle = query.trim().toLowerCase();
    return needle.isEmpty ||
        [
          title,
          area.label,
          description,
          ...aliases,
        ].any((value) => value.toLowerCase().contains(needle));
  }
}

/// Searches compile-time metadata; it does not request school or personal data.
List<ServiceDescriptor> searchableServices(
  List<WorkspaceDestination> destinations,
) => [
  for (final destination in destinations)
    if (destination.id != 'today' &&
        destination.id != 'more' &&
        destination.id != 'graduate-credit-map' &&
        destination.id != 'undergraduate' &&
        destination.id != 'graduate')
      _destinationDescriptor(destination),
  const ServiceDescriptor(
    officialId: 'official-print-guide',
    officialTitle: '自助打印使用指南',
    area: ServiceArea.spaces,
    aliases: ['打印', '自助打印'],
    description: '智慧北航官方使用指南',
    sensitivity: '公开信息',
    cachePolicy: '前往官网',
  ),
  const ServiceDescriptor(
    officialId: 'official-housing-guide',
    officialTitle: '学生公寓办理流程',
    area: ServiceArea.campus,
    aliases: ['宿舍', '住宿', '入住', '退宿'],
    description: '学生中心公寓业务指南',
    sensitivity: '公开信息',
    cachePolicy: '前往官网',
  ),
  const ServiceDescriptor(
    officialId: 'official-lectures',
    officialTitle: '学术文化活动',
    area: ServiceArea.information,
    aliases: ['讲座', '学术', '演出'],
    description: '学校官网学术文化栏目',
    sensitivity: '公开信息',
    cachePolicy: '前往官网',
  ),
  const ServiceDescriptor(
    officialId: 'official-network-guide',
    officialTitle: '网络服务指南',
    area: ServiceArea.support,
    aliases: ['网络', '报修', '校园网'],
    description: '网络信息中心服务指南',
    sensitivity: '公开信息',
    cachePolicy: '前往官网',
  ),
];

/// Browsing and local search must classify the same destination identically.
ServiceArea serviceArea(WorkspaceDestination destination) {
  if (const {
    'notices',
    'career-events',
    'campus-activities',
  }.contains(destination.id)) {
    return ServiceArea.information;
  }
  return switch (destination.section) {
    WorkspaceSection.workbench => ServiceArea.daily,
    WorkspaceSection.academics => ServiceArea.academic,
    WorkspaceSection.spaces => ServiceArea.spaces,
    WorkspaceSection.campus => ServiceArea.campus,
    null => ServiceArea.support,
  };
}

ServiceDescriptor _destinationDescriptor(WorkspaceDestination destination) {
  final id = destination.id;
  return ServiceDescriptor(
    destination: destination,
    area: serviceArea(destination),
    aliases: id == 'settings'
        ? const ['账号与设置', '账户', '偏好', '外观', '隐私']
        : switch (id) {
            'schedule' => const ['查课表', '上课'],
            'grades' => const ['绩点', 'GPA', '加权', '学分', '分数', '成绩单'],
            'exams' => const ['考试', '考试安排', '考场', '座号', '期末'],
            'learning' => const ['SPOC', '课件', '资料', '测验', '课程公告', '在线学习'],
            'bykc' => const ['博雅课程', '素质课', '讲座', '选课'],
            'academic' => const [
              '教务',
              '本科',
              '本科生教务',
              '研究生',
              '研究生教务',
              '培养方案',
              '学籍',
              '学分',
              'byxt',
              'gsmis',
            ],
            'homework' => const ['作业', '截止'],
            'teaching-evaluation' => const ['评教', '学评教', '问卷'],
            'library' => const ['查书', '书目', '馆藏', '座位', '选座'],
            'library-loans' => const ['图书与借阅', '借书', '借阅', '还书'],
            'cloud-print' => const ['云打印', '打印', '自助打印', '文印', '图书馆打印', '上传打印'],
            'shuttle' => const ['校车', '班车', '摆渡车'],
            'classroom' => const ['空教室', '自习'],
            'cgyy' => const ['研讨室', '场馆'],
            'campus-card' => const ['校园卡', '余额'],
            'network-account' => const ['网费', '流量', '校园网', '网络账户'],
            'bhpan' => const ['北航云盘', '云盘', '网盘', 'bhpan', '文件', '分享链接', '秒传'],
            'finance-incomes' => const ['财务', '助研', '津贴', '助学金', '劳务费'],
            'exercise' => const ['阳光', 'TD', '体锻', '体育', '打卡', '课外锻炼'],
            'notices' => const [
              '通知',
              '公告',
              '教务部',
              '学生中心',
              '体育部',
              '研究生院',
              '新闻网',
            ],
            'career-events' => const ['就业', '宣讲', '双选会', '招聘'],
            'campus-activities' => const ['讲座', '学术', '演出', '学术文化'],
            'checkin' => const ['签到', '打卡'],
            'tasks' => const ['本机待办', '提醒'],
            'network-diagnostics' => const ['接口状态', '诊断', '耗时', '连通性'],
            _ => const [],
          },
    description: id == 'settings'
        ? '账号、外观、通知与本机隐私管理'
        : switch (id) {
            'network-diagnostics' => '查看各模块实时可用性、缓存与响应耗时',
            'library' => '图书馆座位及公开书目入口',
            'library-loans' => '查看本人借阅与应还日期',
            'cloud-print' => '上传文档至图书馆待打印队列、预览与查看打印点',
            'shuttle' => '校车时刻表与班次',
            'campus-card' => '查看校园卡余额',
            'network-account' => '查看网费余额与校园网流量',
            'bhpan' => '浏览个人与共享文档库、全盘搜索、上传下载、打开分享与直印',
            'exercise' => '查看阳光认定、TD 线与赛事奖励次数',
            'notices' => '汇总教务、研究生、学生服务、体育和学校公告',
            'finance-incomes' => '查看助研津贴、助学金与劳务费记录',
            'teaching-evaluation' => '查看本学期课程评教进度',
            'academic' => '按身份自动进入本科或研究生教务中心',
            'exams' => '查看本学期考试时间、考场与座号',
            'campus-activities' => '学校官网讲座与演出，含活动时间和地点',
            _ => '打开${destination.title}',
          },
    sensitivity: switch (id) {
      'campus-card' ||
      'exercise' ||
      'finance-incomes' ||
      'network-account' ||
      'library-loans' ||
      'grades' => '个人敏感信息',
      'settings' => '本机设置',
      'notices' ||
      'shuttle' ||
      'career-events' ||
      'campus-activities' => '公开信息',
      _ => '按功能权限读取',
    },
    cachePolicy: id == 'settings'
        ? '本机数据'
        : id == 'campus-card' ||
              id == 'exercise' ||
              id == 'finance-incomes' ||
              id == 'network-account' ||
              id == 'library-loans' ||
              id == 'cloud-print' ||
              id == 'bhpan'
        ? '按需读取'
        : '遵循该功能的缓存策略',
  );
}

Future<void> openServiceDescriptor(
  BuildContext context,
  WorkspaceContext workspace,
  ServiceDescriptor entry,
) async {
  if (entry.destination != null) {
    workspace.openFeature(entry.id);
    return;
  }
  final links = workspace.capabilities.studentServiceLinks;
  if (links == null) return;
  var opened = false;
  try {
    opened = await openSchoolLink(
      context,
      links.studentServiceUrl(entry.id) ?? '',
    );
  } catch (_) {
    opened = false;
  }
  if (!opened && context.mounted) await showSchoolLinkError(context);
}

/// Shared service search field and grouped local results on the More page.
class ServiceSearchContent extends StatelessWidget {
  const ServiceSearchContent({
    super.key,
    required this.workspace,
    required this.destinations,
    required this.controller,
    required this.query,
    required this.onChanged,
  });

  final WorkspaceContext workspace;
  final List<WorkspaceDestination> destinations;
  final TextEditingController controller;
  final String query;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final showResults = query.trim().isNotEmpty;
    final matches = !showResults
        ? const <ServiceDescriptor>[]
        : searchableServices(destinations)
              .where((entry) => entry.matches(query))
              .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            GinkgoSpacing.pageInset,
            GinkgoSpacing.md,
            GinkgoSpacing.pageInset,
            GinkgoSpacing.xs,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: GinkgoSpacing.touchTarget,
            ),
            child: CupertinoSearchTextField(
              key: const Key('service-search'),
              controller: controller,
              placeholder: '搜索服务，如 TD、选课、校车',
              onChanged: onChanged,
            ),
          ),
        ),
        if (showResults && matches.isEmpty)
          const AppleSection(
            children: [
              AppleEmptyState(title: '没有找到服务', description: '试试其他名称或查看学校官网。'),
            ],
          ),
        if (showResults)
          for (final area in ServiceArea.values)
            if (matches.any((entry) => entry.area == area))
              AppleSection(
                header: Text(area.label),
                children: [
                  for (final entry in matches.where(
                    (entry) => entry.area == area,
                  ))
                    AppleListTile(
                      key: Key('service-result-${entry.id}'),
                      leading: Icon(entry.icon),
                      title: Text(entry.title),
                      subtitle: Text(
                        '${entry.description}${entry.destination == null
                            ? workspace.capabilities.studentServiceLinks != null
                                  ? ' · 前往官网 ↗'
                                  : ' · 暂未接入'
                            : ''}',
                      ),
                      trailing:
                          entry.destination == null &&
                              workspace.capabilities.studentServiceLinks == null
                          ? null
                          : entry.destination == null
                          ? Icon(
                              CupertinoIcons.arrow_up_right_square,
                              size: GinkgoIconTokens.glyphMd,
                              color: CupertinoColors.secondaryLabel.resolveFrom(
                                context,
                              ),
                            )
                          : Icon(
                              CupertinoIcons.chevron_right,
                              size: GinkgoIconTokens.chevron,
                              color: CupertinoColors.tertiaryLabel.resolveFrom(
                                context,
                              ),
                            ),
                      onTap:
                          entry.destination == null &&
                              workspace.capabilities.studentServiceLinks == null
                          ? null
                          : () => openServiceDescriptor(
                              context,
                              workspace,
                              entry,
                            ),
                    ),
                ],
              ),
      ],
    );
  }
}

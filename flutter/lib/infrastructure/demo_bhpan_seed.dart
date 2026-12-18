import 'dart:convert';
import 'dart:typed_data';

import 'package:ginkgo_mirror/application/bhpan.dart';

class DemoBhpanNode {
  DemoBhpanNode({
    required this.id,
    required this.parentId,
    required this.name,
    required this.kind,
    required this.scope,
    this.sizeBytes,
    required this.modifiedAt,
    this.bytes,
  });

  final String id;
  String? parentId;
  String name;
  final BhpanItemKind kind;
  BhpanScope scope;
  int? sizeBytes;
  int modifiedAt;
  Uint8List? bytes;

  BhpanItem toItem({String? parentPath}) => BhpanItem(
    id: id,
    name: name,
    kind: kind,
    sizeBytes: sizeBytes,
    modifiedAt: modifiedAt,
    scope: scope,
    parentPath: parentPath,
    rev: kind == BhpanItemKind.file ? 'demo-rev-$id' : null,
  );
}

class DemoBhpanShareDef {
  const DemoBhpanShareDef({
    required this.shareId,
    required this.title,
    required this.rootId,
    this.password,
    required this.canDownload,
    required this.canSave,
    required this.canUpload,
    this.expiresAt,
  });

  final String shareId;
  final String title;
  final String rootId;
  final String? password;
  final bool canDownload;
  final bool canSave;
  final bool canUpload;
  final String? expiresAt;
}

final Uint8List demoBhpanSyntheticPdf = Uint8List.fromList(
  utf8.encode(
    '%PDF-1.4\n1 0 obj << /Type /Catalog /Pages 2 0 R >> endobj\n'
    '2 0 obj << /Type /Pages /Kids [] /Count 0 >> endobj\n%%EOF\n',
  ),
);

/// Populates a realistic synthetic BUAA Cloud Drive tree (zero real data).
void seedDemoBhpanTree(
  Map<String, DemoBhpanNode> nodes,
  Map<String, DemoBhpanShareDef> shares,
) {
  const t0 = 1797480000;
  void add(DemoBhpanNode node) => nodes[node.id] = node;

  // Document library roots.
  for (final root in [
    ('gns://demo-personal', '个人文档库（合成）', BhpanScope.personal, t0),
    ('gns://demo-shared', '实验室共享文档库（合成）', BhpanScope.shared, t0 - 3600),
    ('gns://demo-dept', '学院公共文档库（合成）', BhpanScope.department, t0 - 7200),
    ('gns://demo-group', '航模队群组文档库（合成）', BhpanScope.group, t0 - 10800),
  ]) {
    add(
      DemoBhpanNode(
        id: root.$1,
        parentId: null,
        name: root.$2,
        kind: BhpanItemKind.folder,
        scope: root.$3,
        modifiedAt: root.$4,
      ),
    );
  }

  // Personal folders & files.
  add(
    DemoBhpanNode(
      id: 'gns://demo-personal/courses',
      parentId: 'gns://demo-personal',
      name: '课程资料',
      kind: BhpanItemKind.folder,
      scope: BhpanScope.personal,
      modifiedAt: t0 - 1800,
    ),
  );
  add(
    DemoBhpanNode(
      id: 'gns://demo-personal/courses/aero',
      parentId: 'gns://demo-personal/courses',
      name: '空气动力学',
      kind: BhpanItemKind.folder,
      scope: BhpanScope.personal,
      modifiedAt: t0 - 2000,
    ),
  );
  add(
    DemoBhpanNode(
      id: 'gns://demo-personal/courses/aero/ch3',
      parentId: 'gns://demo-personal/courses/aero',
      name: '第3章_机翼升力理论.pdf',
      kind: BhpanItemKind.file,
      scope: BhpanScope.personal,
      sizeBytes: 2457600,
      modifiedAt: t0 - 2200,
      bytes: demoBhpanSyntheticPdf,
    ),
  );
  add(
    DemoBhpanNode(
      id: 'gns://demo-personal/courses/aero/tpl',
      parentId: 'gns://demo-personal/courses/aero',
      name: '风洞实验报告模板.docx',
      kind: BhpanItemKind.file,
      scope: BhpanScope.personal,
      sizeBytes: 655360,
      modifiedAt: t0 - 3000,
      bytes: Uint8List.fromList(utf8.encode('Synthetic DOCX template')),
    ),
  );
  add(
    DemoBhpanNode(
      id: 'gns://demo-personal/courses/num',
      parentId: 'gns://demo-personal/courses',
      name: '数值分析',
      kind: BhpanItemKind.folder,
      scope: BhpanScope.personal,
      modifiedAt: t0 - 5000,
    ),
  );
  add(
    DemoBhpanNode(
      id: 'gns://demo-personal/courses/num/review',
      parentId: 'gns://demo-personal/courses/num',
      name: '数值分析期末复习提纲.pdf',
      kind: BhpanItemKind.file,
      scope: BhpanScope.personal,
      sizeBytes: 1153433,
      modifiedAt: t0 - 5400,
      bytes: demoBhpanSyntheticPdf,
    ),
  );
  add(
    DemoBhpanNode(
      id: 'gns://demo-personal/courses/num/code',
      parentId: 'gns://demo-personal/courses/num',
      name: '作业3_插值算法代码.zip',
      kind: BhpanItemKind.file,
      scope: BhpanScope.personal,
      sizeBytes: 5033164,
      modifiedAt: t0 - 6000,
      bytes: Uint8List.fromList(const [0x50, 0x4B, 0x05, 0x06]),
    ),
  );
  add(
    DemoBhpanNode(
      id: 'gns://demo-personal/research',
      parentId: 'gns://demo-personal',
      name: '科研与论文',
      kind: BhpanItemKind.folder,
      scope: BhpanScope.personal,
      modifiedAt: t0 - 8000,
    ),
  );
  add(
    DemoBhpanNode(
      id: 'gns://demo-personal/research/proposal',
      parentId: 'gns://demo-personal/research',
      name: '开题报告_合成终稿.pdf',
      kind: BhpanItemKind.file,
      scope: BhpanScope.personal,
      sizeBytes: 3355443,
      modifiedAt: t0 - 8200,
      bytes: demoBhpanSyntheticPdf,
    ),
  );
  add(
    DemoBhpanNode(
      id: 'gns://demo-personal/guide',
      parentId: 'gns://demo-personal',
      name: '2026秋季选课与实验指南.pdf',
      kind: BhpanItemKind.file,
      scope: BhpanScope.personal,
      sizeBytes: 839680,
      modifiedAt: t0 - 900,
      bytes: demoBhpanSyntheticPdf,
    ),
  );
  add(
    DemoBhpanNode(
      id: 'gns://demo-personal/dataset',
      parentId: 'gns://demo-personal',
      name: '风洞流场数据集_大文件样例.tar.gz',
      kind: BhpanItemKind.file,
      scope: BhpanScope.personal,
      sizeBytes: 134217728,
      modifiedAt: t0 - 15000,
      bytes: Uint8List.fromList(utf8.encode('Synthetic archive header')),
    ),
  );

  // Shared, Department, Group files.
  add(
    DemoBhpanNode(
      id: 'gns://demo-shared/safety',
      parentId: 'gns://demo-shared',
      name: '实验室安全准入规范.pdf',
      kind: BhpanItemKind.file,
      scope: BhpanScope.shared,
      sizeBytes: 972800,
      modifiedAt: t0 - 4000,
      bytes: demoBhpanSyntheticPdf,
    ),
  );
  add(
    DemoBhpanNode(
      id: 'gns://demo-dept/plan',
      parentId: 'gns://demo-dept',
      name: '2026本科培养方案修订版.pdf',
      kind: BhpanItemKind.file,
      scope: BhpanScope.department,
      sizeBytes: 1887436,
      modifiedAt: t0 - 9000,
      bytes: demoBhpanSyntheticPdf,
    ),
  );
  add(
    DemoBhpanNode(
      id: 'gns://demo-group/airfoil',
      parentId: 'gns://demo-group',
      name: '翼型升阻比参数对比.xlsx',
      kind: BhpanItemKind.file,
      scope: BhpanScope.group,
      sizeBytes: 532480,
      modifiedAt: t0 - 11000,
      bytes: Uint8List.fromList(utf8.encode('Synthetic XLSX')),
    ),
  );

  // Received share roots & files.
  add(
    DemoBhpanNode(
      id: 'gns://share-demo01',
      parentId: null,
      name: '2026数值分析共享资料包',
      kind: BhpanItemKind.folder,
      scope: BhpanScope.receivedShare,
      modifiedAt: t0 - 1200,
    ),
  );
  add(
    DemoBhpanNode(
      id: 'gns://share-demo01/exam',
      parentId: 'gns://share-demo01',
      name: '历年试题汇编（合成）.pdf',
      kind: BhpanItemKind.file,
      scope: BhpanScope.receivedShare,
      sizeBytes: 1992294,
      modifiedAt: t0 - 1400,
      bytes: demoBhpanSyntheticPdf,
    ),
  );
  add(
    DemoBhpanNode(
      id: 'gns://share-demo01/formula',
      parentId: 'gns://share-demo01',
      name: '公式速查表.png',
      kind: BhpanItemKind.file,
      scope: BhpanScope.receivedShare,
      sizeBytes: 421888,
      modifiedAt: t0 - 1500,
      bytes: Uint8List.fromList(const [0x89, 0x50, 0x4E, 0x47]),
    ),
  );
  add(
    DemoBhpanNode(
      id: 'gns://share-demo02',
      parentId: null,
      name: '课程作业提交共享目录',
      kind: BhpanItemKind.folder,
      scope: BhpanScope.receivedShare,
      modifiedAt: t0 - 600,
    ),
  );
  add(
    DemoBhpanNode(
      id: 'gns://share-demo02/readme',
      parentId: 'gns://share-demo02',
      name: '作业提交规范说明.pdf',
      kind: BhpanItemKind.file,
      scope: BhpanScope.receivedShare,
      sizeBytes: 312000,
      modifiedAt: t0 - 700,
      bytes: demoBhpanSyntheticPdf,
    ),
  );
  add(
    DemoBhpanNode(
      id: 'gns://share-demo03',
      parentId: null,
      name: '北航校历_2026合成版.pdf',
      kind: BhpanItemKind.file,
      scope: BhpanScope.receivedShare,
      sizeBytes: 742400,
      modifiedAt: t0 - 500,
      bytes: demoBhpanSyntheticPdf,
    ),
  );

  shares['DEMO01'] = const DemoBhpanShareDef(
    shareId: 'DEMO01',
    title: '2026数值分析共享资料包',
    rootId: 'gns://share-demo01',
    canDownload: true,
    canSave: true,
    canUpload: false,
    expiresAt: '2027-01-31',
  );
  shares['DEMO02'] = const DemoBhpanShareDef(
    shareId: 'DEMO02',
    title: '课程作业提交共享目录',
    rootId: 'gns://share-demo02',
    password: 'buaa',
    canDownload: true,
    canSave: true,
    canUpload: true,
    expiresAt: '2026-12-31',
  );
  shares['DEMO03'] = const DemoBhpanShareDef(
    shareId: 'DEMO03',
    title: '北航校历_2026合成版.pdf',
    rootId: 'gns://share-demo03',
    canDownload: true,
    canSave: true,
    canUpload: false,
    expiresAt: '永久有效',
  );
}

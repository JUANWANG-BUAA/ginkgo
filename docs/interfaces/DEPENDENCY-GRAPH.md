# Flutter 目录依赖图（生成）

> 本文件由 `scripts/generate-interface-index.py` 从源码生成，请勿手工编辑。
> 修改接口后运行 `python3 scripts/generate-interface-index.py` 重新生成；
> 手工总览与分层说明见 [INTERFACE-INDEX.md](../INTERFACE-INDEX.md)。

按目录分组统计：37 个分组节点（其中 35 个有出向依赖）、173 条跨组依赖。箭头方向为「依赖方 → 被依赖方」。

## 依赖图

```mermaid
flowchart LR
  n_app["app"]
  n_application["application"]
  n_design["design"]
  n_features_academic["features/academic"]
  n_features_auth["features/auth"]
  n_features_bhpan["features/bhpan"]
  n_features_bykc["features/bykc"]
  n_features_campus["features/campus"]
  n_features_campus_card["features/campus_card"]
  n_features_career["features/career"]
  n_features_cgyy["features/cgyy"]
  n_features_checkin["features/checkin"]
  n_features_classroom["features/classroom"]
  n_features_cloud_print["features/cloud_print"]
  n_features_evaluation["features/evaluation"]
  n_features_exercise["features/exercise"]
  n_features_finance["features/finance"]
  n_features_grades["features/grades"]
  n_features_graduate["features/graduate"]
  n_features_homework["features/homework"]
  n_features_learning["features/learning"]
  n_features_library["features/library"]
  n_features_network_account["features/network_account"]
  n_features_notices["features/notices"]
  n_features_schedule["features/schedule"]
  n_features_settings["features/settings"]
  n_features_shuttle["features/shuttle"]
  n_features_tasks["features/tasks"]
  n_features_today["features/today"]
  n_features_undergraduate["features/undergraduate"]
  n_infrastructure["infrastructure"]
  n_platform["platform"]
  n_root["root"]
  n_shared["shared"]
  n_src["src"]
  n_widgets["widgets"]
  n_workspace["workspace"]
  n_app --> n_application
  n_app --> n_design
  n_app --> n_features_auth
  n_app --> n_features_settings
  n_app --> n_infrastructure
  n_app --> n_platform
  n_app --> n_root
  n_app --> n_shared
  n_app --> n_widgets
  n_app --> n_workspace
  n_application --> n_src
  n_features_academic --> n_application
  n_features_academic --> n_features_graduate
  n_features_academic --> n_features_undergraduate
  n_features_academic --> n_widgets
  n_features_auth --> n_application
  n_features_auth --> n_design
  n_features_auth --> n_shared
  n_features_auth --> n_widgets
  n_features_bhpan --> n_application
  n_features_bhpan --> n_design
  n_features_bhpan --> n_widgets
  n_features_bykc --> n_application
  n_features_bykc --> n_design
  n_features_bykc --> n_shared
  n_features_bykc --> n_widgets
  n_features_campus --> n_application
  n_features_campus --> n_shared
  n_features_campus --> n_widgets
  n_features_campus_card --> n_application
  n_features_campus_card --> n_design
  n_features_campus_card --> n_shared
  n_features_campus_card --> n_widgets
  n_features_career --> n_application
  n_features_career --> n_shared
  n_features_career --> n_widgets
  n_features_cgyy --> n_application
  n_features_cgyy --> n_design
  n_features_cgyy --> n_shared
  n_features_cgyy --> n_widgets
  n_features_checkin --> n_application
  n_features_checkin --> n_design
  n_features_checkin --> n_shared
  n_features_checkin --> n_widgets
  n_features_classroom --> n_application
  n_features_classroom --> n_design
  n_features_classroom --> n_features_academic
  n_features_classroom --> n_shared
  n_features_classroom --> n_widgets
  n_features_cloud_print --> n_application
  n_features_cloud_print --> n_design
  n_features_cloud_print --> n_widgets
  n_features_evaluation --> n_application
  n_features_evaluation --> n_design
  n_features_evaluation --> n_shared
  n_features_evaluation --> n_widgets
  n_features_exercise --> n_application
  n_features_exercise --> n_design
  n_features_exercise --> n_widgets
  n_features_finance --> n_application
  n_features_finance --> n_design
  n_features_finance --> n_shared
  n_features_finance --> n_widgets
  n_features_grades --> n_application
  n_features_grades --> n_design
  n_features_grades --> n_shared
  n_features_grades --> n_widgets
  n_features_graduate --> n_application
  n_features_graduate --> n_design
  n_features_graduate --> n_widgets
  n_features_homework --> n_application
  n_features_homework --> n_design
  n_features_homework --> n_shared
  n_features_homework --> n_widgets
  n_features_learning --> n_application
  n_features_learning --> n_design
  n_features_learning --> n_shared
  n_features_learning --> n_widgets
  n_features_library --> n_application
  n_features_library --> n_design
  n_features_library --> n_shared
  n_features_library --> n_widgets
  n_features_network_account --> n_application
  n_features_network_account --> n_design
  n_features_network_account --> n_shared
  n_features_network_account --> n_widgets
  n_features_notices --> n_application
  n_features_notices --> n_design
  n_features_notices --> n_widgets
  n_features_schedule --> n_application
  n_features_schedule --> n_design
  n_features_schedule --> n_shared
  n_features_schedule --> n_widgets
  n_features_settings --> n_application
  n_features_settings --> n_design
  n_features_settings --> n_features_learning
  n_features_settings --> n_platform
  n_features_settings --> n_shared
  n_features_settings --> n_widgets
  n_features_shuttle --> n_application
  n_features_shuttle --> n_design
  n_features_shuttle --> n_shared
  n_features_shuttle --> n_widgets
  n_features_tasks --> n_application
  n_features_tasks --> n_design
  n_features_tasks --> n_features_homework
  n_features_tasks --> n_shared
  n_features_tasks --> n_widgets
  n_features_today --> n_application
  n_features_today --> n_design
  n_features_today --> n_features_homework
  n_features_today --> n_features_settings
  n_features_today --> n_features_tasks
  n_features_today --> n_shared
  n_features_today --> n_widgets
  n_features_undergraduate --> n_application
  n_features_undergraduate --> n_design
  n_features_undergraduate --> n_shared
  n_features_undergraduate --> n_widgets
  n_infrastructure --> n_application
  n_infrastructure --> n_platform
  n_infrastructure --> n_shared
  n_infrastructure --> n_src
  n_platform --> n_application
  n_platform --> n_design
  n_platform --> n_shared
  n_platform --> n_widgets
  n_root --> n_app
  n_root --> n_application
  n_root --> n_design
  n_root --> n_infrastructure
  n_root --> n_platform
  n_root --> n_shared
  n_root --> n_widgets
  n_root --> n_workspace
  n_shared --> n_application
  n_shared --> n_design
  n_widgets --> n_application
  n_widgets --> n_design
  n_widgets --> n_shared
  n_workspace --> n_app
  n_workspace --> n_application
  n_workspace --> n_design
  n_workspace --> n_features_academic
  n_workspace --> n_features_bhpan
  n_workspace --> n_features_bykc
  n_workspace --> n_features_campus
  n_workspace --> n_features_campus_card
  n_workspace --> n_features_career
  n_workspace --> n_features_cgyy
  n_workspace --> n_features_checkin
  n_workspace --> n_features_classroom
  n_workspace --> n_features_cloud_print
  n_workspace --> n_features_evaluation
  n_workspace --> n_features_exercise
  n_workspace --> n_features_finance
  n_workspace --> n_features_grades
  n_workspace --> n_features_graduate
  n_workspace --> n_features_homework
  n_workspace --> n_features_learning
  n_workspace --> n_features_library
  n_workspace --> n_features_network_account
  n_workspace --> n_features_notices
  n_workspace --> n_features_schedule
  n_workspace --> n_features_settings
  n_workspace --> n_features_shuttle
  n_workspace --> n_features_tasks
  n_workspace --> n_features_today
  n_workspace --> n_features_undergraduate
  n_workspace --> n_infrastructure
  n_workspace --> n_root
  n_workspace --> n_shared
  n_workspace --> n_widgets
```

## 循环依赖

以下分组互相依赖，构成强连通分量。Dart 门禁已约束部分分层方向，但并不禁止所有目录循环；改动前先确认是否真的需要双向引用。

- **3 个分组**：`app`、`root`、`workspace`

```mermaid
flowchart LR
  n_app --> n_root
  n_app --> n_workspace
  n_root --> n_app
  n_root --> n_workspace
  n_workspace --> n_app
  n_workspace --> n_root
```

## 文件级循环

目录分组环不代表文件环。以下按实际源码文件运行强连通分量检测；生成绑定不作为扫描源。

未发现多文件强连通分量。


## 跨目录依赖证据

覆盖单双引号、相对路径、import/export/part 与条件导入的全部候选；忽略注释和字符串中的伪指令。这是词法依赖扫描，不是 Dart AST/类型分析；条件分支可能产生保守的潜在依赖。

| 来源 | 目标 |
| --- | --- |
| `flutter/lib/app/ginkgo_app.dart:4` | `flutter/lib/application/external_links.dart` |
| `flutter/lib/app/ginkgo_app.dart:9` | `flutter/lib/application/startup_update_controller.dart` |
| `flutter/lib/app/ginkgo_app.dart:12` | `flutter/lib/application/task_storage_scope.dart` |
| `flutter/lib/app/ginkgo_app.dart:8` | `flutter/lib/design/ginkgo_theme.dart` |
| `flutter/lib/app/ginkgo_app.dart:11` | `flutter/lib/features/settings/startup_update_hint.dart` |
| `flutter/lib/app/ginkgo_app.dart:13` | `flutter/lib/infrastructure/task_storage.dart` |
| `flutter/lib/app/ginkgo_app.dart:5` | `flutter/lib/platform/external_links.dart` |
| `flutter/lib/app/ginkgo_app.dart:7` | `flutter/lib/shared/app_preferences.dart` |
| `flutter/lib/app/ginkgo_app.dart:6` | `flutter/lib/widgets/school_links.dart` |
| `flutter/lib/app/ginkgo_app.dart:10` | `flutter/lib/widgets/top_bounce_scroll_physics.dart` |
| `flutter/lib/app/ginkgo_session_controller.dart:5` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/app/ginkgo_session_controller.dart:7` | `flutter/lib/application/failure_message.dart` |
| `flutter/lib/app/ginkgo_session_controller.dart:8` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/app/ginkgo_session_controller.dart:9` | `flutter/lib/application/service_health.dart` |
| `flutter/lib/app/ginkgo_session_controller.dart:10` | `flutter/lib/application/session_memory_cache.dart` |
| `flutter/lib/app/ginkgo_session_controller.dart:11` | `flutter/lib/application/session_reauth.dart` |
| `flutter/lib/app/ginkgo_session_controller.dart:12` | `flutter/lib/shared/app_preferences.dart` |
| `flutter/lib/app/ginkgo_session_shell.dart:8` | `flutter/lib/application/auth_challenge.dart` |
| `flutter/lib/app/ginkgo_session_shell.dart:9` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/app/ginkgo_session_shell.dart:10` | `flutter/lib/application/maintenance.dart` |
| `flutter/lib/app/ginkgo_session_shell.dart:11` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/app/ginkgo_session_shell.dart:12` | `flutter/lib/application/platform_actions.dart` |
| `flutter/lib/app/ginkgo_session_shell.dart:13` | `flutter/lib/application/service_capabilities.dart` |
| `flutter/lib/app/ginkgo_session_shell.dart:14` | `flutter/lib/application/startup_update_controller.dart` |
| `flutter/lib/app/ginkgo_session_shell.dart:15` | `flutter/lib/features/auth/login_page.dart` |
| `flutter/lib/app/ginkgo_session_shell.dart:16` | `flutter/lib/features/auth/session_recovery_page.dart` |
| `flutter/lib/app/ginkgo_session_shell.dart:17` | `flutter/lib/platform/update_gate.dart` |
| `flutter/lib/app/ginkgo_session_shell.dart:18` | `flutter/lib/shared/app_preferences.dart` |
| `flutter/lib/app/ginkgo_session_shell.dart:19` | `flutter/lib/startup_page.dart` |
| `flutter/lib/app/ginkgo_session_shell.dart:20` | `flutter/lib/workspace/workspace_shell.dart` |
| `flutter/lib/application/contracts.dart:17` | `flutter/lib/src/rust/api/live.dart` |
| `flutter/lib/application/contracts.dart:24` | `flutter/lib/src/rust/api/live/academic.dart` |
| `flutter/lib/application/contracts.dart:25` | `flutter/lib/src/rust/api/live/campus_info.dart` |
| `flutter/lib/application/contracts.dart:26` | `flutter/lib/src/rust/api/live/homework.dart` |
| `flutter/lib/application/contracts.dart:27` | `flutter/lib/src/rust/api/live/library.dart` |
| `flutter/lib/application/contracts.dart:29` | `flutter/lib/src/rust/api/mirror.dart` |
| `flutter/lib/application/failures.dart:1` | `flutter/lib/src/rust/api/mirror.dart` |
| `flutter/lib/application/failures.dart:2` | `flutter/lib/src/rust/api/rules.dart` |
| `flutter/lib/features/academic/academic_hub_page.dart:3` | `flutter/lib/application/graduate_credit_map.dart` |
| `flutter/lib/features/academic/academic_hub_page.dart:4` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/features/academic/academic_hub_page.dart:5` | `flutter/lib/features/graduate/graduate_page.dart` |
| `flutter/lib/features/academic/academic_hub_page.dart:6` | `flutter/lib/features/undergraduate/undergraduate_page.dart` |
| `flutter/lib/features/academic/rules_page.dart:6` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/academic/rules_page.dart:5` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/features/academic/rules_page.dart:3` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/academic/rules_page.dart:4` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/auth/login_brand_header.dart:3` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/auth/login_brand_header.dart:4` | `flutter/lib/widgets/ginkgo_mark.dart` |
| `flutter/lib/features/auth/login_challenge_row.dart:3` | `flutter/lib/application/auth_challenge.dart` |
| `flutter/lib/features/auth/login_challenge_row.dart:4` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/auth/login_credential_field.dart:2` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/auth/login_feedback.dart:5` | `flutter/lib/design/tokens/layout.dart` |
| `flutter/lib/features/auth/login_feedback.dart:4` | `flutter/lib/design/tokens/spacing.dart` |
| `flutter/lib/features/auth/login_feedback.dart:3` | `flutter/lib/design/tokens/typography.dart` |
| `flutter/lib/features/auth/login_feedback.dart:6` | `flutter/lib/shared/app_preferences.dart` |
| `flutter/lib/features/auth/login_form_section.dart:3` | `flutter/lib/application/auth_challenge.dart` |
| `flutter/lib/features/auth/login_form_section.dart:4` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/auth/login_form_section.dart:5` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/auth/login_form_section.dart:6` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/auth/login_page.dart:18` | `flutter/lib/application/auth_challenge.dart` |
| `flutter/lib/features/auth/login_page.dart:10` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/auth/login_page.dart:8` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/features/auth/login_page.dart:19` | `flutter/lib/application/saved_credential.dart` |
| `flutter/lib/features/auth/login_page.dart:9` | `flutter/lib/application/service_capabilities.dart` |
| `flutter/lib/features/auth/login_page.dart:6` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/auth/login_page.dart:12` | `flutter/lib/shared/app_preferences.dart` |
| `flutter/lib/features/auth/login_page.dart:7` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/auth/login_retry_pause.dart:3` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/auth/login_route_selector.dart:3` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/auth/login_route_selector.dart:4` | `flutter/lib/design/tokens/spacing.dart` |
| `flutter/lib/features/auth/login_route_selector.dart:5` | `flutter/lib/design/tokens/typography.dart` |
| `flutter/lib/features/auth/login_route_selector.dart:6` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/auth/session_recovery_page.dart:2` | `flutter/lib/design/tokens/spacing.dart` |
| `flutter/lib/features/auth/session_recovery_page.dart:3` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/bhpan/bhpan_controller.dart:4` | `flutter/lib/application/bhpan.dart` |
| `flutter/lib/features/bhpan/bhpan_controller.dart:5` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/bhpan/bhpan_controller.dart:7` | `flutter/lib/application/delete_journal.dart` |
| `flutter/lib/features/bhpan/bhpan_controller.dart:8` | `flutter/lib/application/pending_deletes.dart` |
| `flutter/lib/features/bhpan/bhpan_controller.dart:10` | `flutter/lib/application/safe_change_notifier.dart` |
| `flutter/lib/features/bhpan/bhpan_controller.dart:9` | `flutter/lib/application/session_memory_cache.dart` |
| `flutter/lib/features/bhpan/bhpan_controller.dart:6` | `flutter/lib/application/upload_file.dart` |
| `flutter/lib/features/bhpan/bhpan_detail_sheet.dart:3` | `flutter/lib/application/bhpan.dart` |
| `flutter/lib/features/bhpan/bhpan_detail_sheet.dart:4` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/bhpan/bhpan_detail_sheet.dart:6` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/bhpan/bhpan_detail_sheet.dart:7` | `flutter/lib/widgets/ginkgo_modal_sheet.dart` |
| `flutter/lib/features/bhpan/bhpan_detail_sheet.dart:8` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/bhpan/bhpan_directory_projection.dart:1` | `flutter/lib/application/bhpan.dart` |
| `flutter/lib/features/bhpan/bhpan_files_section.dart:3` | `flutter/lib/application/bhpan.dart` |
| `flutter/lib/features/bhpan/bhpan_files_section.dart:4` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/bhpan/bhpan_files_section.dart:8` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/bhpan/bhpan_files_section.dart:9` | `flutter/lib/widgets/ginkgo_visuals.dart` |
| `flutter/lib/features/bhpan/bhpan_files_section.dart:10` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/bhpan/bhpan_files_section.dart:11` | `flutter/lib/widgets/metric_kit/metric_kit.dart` |
| `flutter/lib/features/bhpan/bhpan_page.dart:6` | `flutter/lib/application/bhpan.dart` |
| `flutter/lib/features/bhpan/bhpan_page.dart:7` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/bhpan/bhpan_page.dart:8` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/features/bhpan/bhpan_page.dart:10` | `flutter/lib/application/platform_actions.dart` |
| `flutter/lib/features/bhpan/bhpan_page.dart:11` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/bhpan/bhpan_page.dart:19` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/bhpan/bhpan_page.dart:20` | `flutter/lib/widgets/ginkgo_visuals.dart` |
| `flutter/lib/features/bhpan/bhpan_page.dart:21` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/bhpan/bhpan_page.dart:22` | `flutter/lib/widgets/long_page_scroll.dart` |
| `flutter/lib/features/bhpan/bhpan_page.dart:23` | `flutter/lib/widgets/school_links.dart` |
| `flutter/lib/features/bhpan/bhpan_page_actions.dart:5` | `flutter/lib/application/bhpan.dart` |
| `flutter/lib/features/bhpan/bhpan_page_actions.dart:6` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/bhpan/bhpan_page_actions.dart:7` | `flutter/lib/application/file_actions.dart` |
| `flutter/lib/features/bhpan/bhpan_page_actions.dart:8` | `flutter/lib/application/homework_files.dart` |
| `flutter/lib/features/bhpan/bhpan_page_actions.dart:9` | `flutter/lib/application/platform_actions.dart` |
| `flutter/lib/features/bhpan/bhpan_page_actions.dart:10` | `flutter/lib/application/upload_file.dart` |
| `flutter/lib/features/bhpan/bhpan_page_actions.dart:15` | `flutter/lib/widgets/mutation_dialog.dart` |
| `flutter/lib/features/bhpan/bhpan_result_rows.dart:3` | `flutter/lib/application/bhpan.dart` |
| `flutter/lib/features/bhpan/bhpan_result_rows.dart:4` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/bhpan/bhpan_search_controller.dart:1` | `flutter/lib/application/bhpan.dart` |
| `flutter/lib/features/bhpan/bhpan_search_controller.dart:2` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/bhpan/bhpan_search_controller.dart:3` | `flutter/lib/application/refresh_section.dart` |
| `flutter/lib/features/bhpan/bhpan_search_controller.dart:4` | `flutter/lib/application/safe_change_notifier.dart` |
| `flutter/lib/features/bhpan/bhpan_search_section.dart:3` | `flutter/lib/application/bhpan.dart` |
| `flutter/lib/features/bhpan/bhpan_search_section.dart:4` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/bhpan/bhpan_search_section.dart:8` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/bhpan/bhpan_search_section.dart:9` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/bhpan/bhpan_share_controller.dart:3` | `flutter/lib/application/bhpan.dart` |
| `flutter/lib/features/bhpan/bhpan_share_controller.dart:4` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/bhpan/bhpan_share_controller.dart:5` | `flutter/lib/application/safe_change_notifier.dart` |
| `flutter/lib/features/bhpan/bhpan_share_section.dart:3` | `flutter/lib/application/bhpan.dart` |
| `flutter/lib/features/bhpan/bhpan_share_section.dart:4` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/bhpan/bhpan_share_section.dart:8` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/bhpan/bhpan_share_section.dart:9` | `flutter/lib/widgets/ginkgo_visuals.dart` |
| `flutter/lib/features/bhpan/bhpan_share_section.dart:10` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/bhpan/bhpan_share_section.dart:11` | `flutter/lib/widgets/metric_kit/metric_hero_card.dart` |
| `flutter/lib/features/bhpan/bhpan_sheets.dart:6` | `flutter/lib/application/bhpan.dart` |
| `flutter/lib/features/bhpan/bhpan_sheets.dart:7` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/bhpan/bhpan_sheets.dart:8` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/bhpan/bhpan_sheets.dart:9` | `flutter/lib/widgets/ginkgo_modal_sheet.dart` |
| `flutter/lib/features/bhpan/bhpan_transfer_controller.dart:6` | `flutter/lib/application/bhpan.dart` |
| `flutter/lib/features/bhpan/bhpan_transfer_controller.dart:7` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/bhpan/bhpan_transfer_controller.dart:8` | `flutter/lib/application/safe_change_notifier.dart` |
| `flutter/lib/features/bhpan/bhpan_transfer_controller.dart:9` | `flutter/lib/application/upload_file.dart` |
| `flutter/lib/features/bhpan/bhpan_widgets.dart:3` | `flutter/lib/application/bhpan.dart` |
| `flutter/lib/features/bhpan/bhpan_widgets.dart:4` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/bhpan/bhpan_widgets.dart:5` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/bhpan/bhpan_widgets.dart:6` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/bhpan/bhpan_widgets.dart:7` | `flutter/lib/widgets/ginkgo_visuals.dart` |
| `flutter/lib/features/bhpan/bhpan_widgets.dart:8` | `flutter/lib/widgets/metric_kit/metric_primitives.dart` |
| `flutter/lib/features/bykc/bykc_course_tile.dart:7` | `flutter/lib/application/bykc.dart` |
| `flutter/lib/features/bykc/bykc_course_tile.dart:8` | `flutter/lib/application/bykc_rules.dart` |
| `flutter/lib/features/bykc/bykc_course_tile.dart:3` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/bykc/bykc_course_tile.dart:4` | `flutter/lib/shared/school_timestamp.dart` |
| `flutter/lib/features/bykc/bykc_course_tile.dart:5` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/bykc/bykc_detail_images.dart:8` | `flutter/lib/application/file_actions.dart` |
| `flutter/lib/features/bykc/bykc_detail_images.dart:9` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/bykc/bykc_detail_images.dart:10` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/bykc/bykc_detail_page.dart:3` | `flutter/lib/application/bykc.dart` |
| `flutter/lib/features/bykc/bykc_detail_page.dart:4` | `flutter/lib/application/bykc_rules.dart` |
| `flutter/lib/features/bykc/bykc_detail_page.dart:5` | `flutter/lib/application/file_actions.dart` |
| `flutter/lib/features/bykc/bykc_detail_page.dart:6` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/bykc/bykc_detail_page.dart:8` | `flutter/lib/shared/school_timestamp.dart` |
| `flutter/lib/features/bykc/bykc_detail_page.dart:9` | `flutter/lib/shared/today_time.dart` |
| `flutter/lib/features/bykc/bykc_detail_page.dart:10` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/bykc/bykc_filter_section.dart:3` | `flutter/lib/application/bykc_rules.dart` |
| `flutter/lib/features/bykc/bykc_filter_section.dart:4` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/bykc/bykc_filter_section.dart:5` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/bykc/bykc_page.dart:5` | `flutter/lib/application/bykc.dart` |
| `flutter/lib/features/bykc/bykc_page.dart:6` | `flutter/lib/application/bykc_rules.dart` |
| `flutter/lib/features/bykc/bykc_page.dart:7` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/bykc/bykc_page.dart:8` | `flutter/lib/application/file_actions.dart` |
| `flutter/lib/features/bykc/bykc_page.dart:9` | `flutter/lib/application/local_feature_store.dart` |
| `flutter/lib/features/bykc/bykc_page.dart:10` | `flutter/lib/application/local_tasks.dart` |
| `flutter/lib/features/bykc/bykc_page.dart:11` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/features/bykc/bykc_page.dart:12` | `flutter/lib/application/task_storage_scope.dart` |
| `flutter/lib/features/bykc/bykc_page.dart:13` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/bykc/bykc_page.dart:19` | `flutter/lib/shared/today_time.dart` |
| `flutter/lib/features/bykc/bykc_page.dart:20` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/bykc/bykc_page.dart:21` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/bykc/bykc_page.dart:22` | `flutter/lib/widgets/long_page_scroll.dart` |
| `flutter/lib/features/bykc/bykc_statistics_view.dart:5` | `flutter/lib/application/bykc.dart` |
| `flutter/lib/features/bykc/bykc_statistics_view.dart:8` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/bykc/bykc_statistics_view.dart:3` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/bykc/bykc_widgets.dart:5` | `flutter/lib/application/bykc.dart` |
| `flutter/lib/features/bykc/bykc_widgets.dart:3` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/campus/campus_activities_page.dart:3` | `flutter/lib/application/campus_activities.dart` |
| `flutter/lib/features/campus/campus_activities_page.dart:4` | `flutter/lib/application/refresh_section.dart` |
| `flutter/lib/features/campus/campus_activities_page.dart:6` | `flutter/lib/shared/school_timestamp.dart` |
| `flutter/lib/features/campus/campus_activities_page.dart:7` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/campus/campus_activities_page.dart:8` | `flutter/lib/widgets/public_information_page.dart` |
| `flutter/lib/features/campus/campus_activities_page.dart:5` | `flutter/lib/widgets/school_links.dart` |
| `flutter/lib/features/campus_card/campus_card_page.dart:6` | `flutter/lib/application/campus_card.dart` |
| `flutter/lib/features/campus_card/campus_card_page.dart:7` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/campus_card/campus_card_page.dart:9` | `flutter/lib/application/session_memory_cache.dart` |
| `flutter/lib/features/campus_card/campus_card_page.dart:10` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/campus_card/campus_card_page.dart:11` | `flutter/lib/shared/app_preferences.dart` |
| `flutter/lib/features/campus_card/campus_card_page.dart:12` | `flutter/lib/shared/currency_format.dart` |
| `flutter/lib/features/campus_card/campus_card_page.dart:13` | `flutter/lib/shared/school_timestamp.dart` |
| `flutter/lib/features/campus_card/campus_card_page.dart:14` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/campus_card/campus_card_page.dart:15` | `flutter/lib/widgets/ginkgo_visuals.dart` |
| `flutter/lib/features/campus_card/campus_card_page.dart:16` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/campus_card/campus_card_page.dart:17` | `flutter/lib/widgets/metric_kit/metric_kit.dart` |
| `flutter/lib/features/campus_card/campus_card_page.dart:18` | `flutter/lib/widgets/sensitive_balance_chrome.dart` |
| `flutter/lib/features/campus_card/campus_pass_card.dart:3` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/campus_card/campus_pass_card.dart:4` | `flutter/lib/widgets/ginkgo_mark.dart` |
| `flutter/lib/features/campus_card/campus_pass_card.dart:5` | `flutter/lib/widgets/press_feedback.dart` |
| `flutter/lib/features/career/career_events_page.dart:5` | `flutter/lib/application/career.dart` |
| `flutter/lib/features/career/career_events_page.dart:6` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/features/career/career_events_page.dart:7` | `flutter/lib/application/refresh_section.dart` |
| `flutter/lib/features/career/career_events_page.dart:9` | `flutter/lib/shared/school_timestamp.dart` |
| `flutter/lib/features/career/career_events_page.dart:10` | `flutter/lib/shared/today_time.dart` |
| `flutter/lib/features/career/career_events_page.dart:11` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/career/career_events_page.dart:2` | `flutter/lib/widgets/date_tile.dart` |
| `flutter/lib/features/career/career_events_page.dart:3` | `flutter/lib/widgets/feature_intro.dart` |
| `flutter/lib/features/career/career_events_page.dart:12` | `flutter/lib/widgets/public_information_page.dart` |
| `flutter/lib/features/career/career_events_page.dart:8` | `flutter/lib/widgets/school_links.dart` |
| `flutter/lib/features/cgyy/cgyy_booking_fields.dart:6` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/cgyy/cgyy_booking_fields.dart:3` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/cgyy/cgyy_booking_form.dart:3` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/cgyy/cgyy_booking_form.dart:4` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/cgyy/cgyy_booking_page.dart:3` | `flutter/lib/application/cgyy_commands.dart` |
| `flutter/lib/features/cgyy/cgyy_booking_page.dart:4` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/features/cgyy/cgyy_booking_page.dart:5` | `flutter/lib/application/session_memory_cache.dart` |
| `flutter/lib/features/cgyy/cgyy_booking_page.dart:14` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/cgyy/cgyy_booking_page.dart:6` | `flutter/lib/design/tokens/spacing.dart` |
| `flutter/lib/features/cgyy/cgyy_booking_page.dart:7` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/cgyy/cgyy_booking_slots.dart:3` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/cgyy/cgyy_booking_write.dart:4` | `flutter/lib/application/cgyy_commands.dart` |
| `flutter/lib/features/cgyy/cgyy_captcha_page.dart:10` | `flutter/lib/application/cgyy_commands.dart` |
| `flutter/lib/features/cgyy/cgyy_captcha_page.dart:11` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/features/cgyy/cgyy_captcha_page.dart:7` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/cgyy/cgyy_captcha_page.dart:8` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/cgyy/cgyy_captcha_page.dart:9` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/cgyy/cgyy_day_page.dart:3` | `flutter/lib/application/cgyy_commands.dart` |
| `flutter/lib/features/cgyy/cgyy_day_page.dart:4` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/features/cgyy/cgyy_day_page.dart:17` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/cgyy/cgyy_day_page.dart:5` | `flutter/lib/shared/school_timestamp.dart` |
| `flutter/lib/features/cgyy/cgyy_day_page.dart:6` | `flutter/lib/shared/today_time.dart` |
| `flutter/lib/features/cgyy/cgyy_day_page.dart:7` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/cgyy/cgyy_day_page.dart:8` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/cgyy/cgyy_day_view.dart:3` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/cgyy/cgyy_day_view.dart:6` | `flutter/lib/shared/school_timestamp.dart` |
| `flutter/lib/features/cgyy/cgyy_day_view.dart:4` | `flutter/lib/widgets/academic_widgets.dart` |
| `flutter/lib/features/cgyy/cgyy_day_view.dart:7` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/cgyy/cgyy_day_view.dart:8` | `flutter/lib/widgets/ginkgo_modal_sheet.dart` |
| `flutter/lib/features/cgyy/cgyy_day_view.dart:5` | `flutter/lib/widgets/reservation_widgets.dart` |
| `flutter/lib/features/cgyy/cgyy_gateway.dart:1` | `flutter/lib/application/cgyy_commands.dart` |
| `flutter/lib/features/cgyy/cgyy_gateway.dart:2` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/features/cgyy/cgyy_lock_code_page.dart:3` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/features/cgyy/cgyy_lock_code_page.dart:9` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/cgyy/cgyy_lock_code_page.dart:4` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/cgyy/cgyy_lock_code_page.dart:5` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/cgyy/cgyy_models.dart:1` | `flutter/lib/application/cgyy_models.dart` |
| `flutter/lib/features/cgyy/cgyy_models.dart:3` | `flutter/lib/application/cgyy_models.dart` |
| `flutter/lib/features/cgyy/cgyy_order_detail_page.dart:3` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/features/cgyy/cgyy_order_detail_page.dart:4` | `flutter/lib/shared/school_timestamp.dart` |
| `flutter/lib/features/cgyy/cgyy_order_detail_page.dart:5` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/cgyy/cgyy_order_detail_page.dart:6` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/cgyy/cgyy_page.dart:3` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/features/cgyy/cgyy_page.dart:4` | `flutter/lib/application/refresh_section.dart` |
| `flutter/lib/features/cgyy/cgyy_page.dart:13` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/cgyy/cgyy_page.dart:5` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/cgyy/cgyy_page.dart:6` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/cgyy/cgyy_review_page.dart:5` | `flutter/lib/application/cgyy_commands.dart` |
| `flutter/lib/features/cgyy/cgyy_review_page.dart:6` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/features/cgyy/cgyy_review_page.dart:10` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/cgyy/cgyy_review_page.dart:3` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/cgyy/cgyy_review_page.dart:4` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/cgyy/cgyy_widgets.dart:4` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/cgyy/cgyy_widgets.dart:3` | `flutter/lib/widgets/academic_widgets.dart` |
| `flutter/lib/features/checkin/checkin_loading.dart:7` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/features/checkin/checkin_loading.dart:5` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/checkin/checkin_loading.dart:6` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/checkin/checkin_page.dart:23` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/checkin/checkin_page.dart:18` | `flutter/lib/application/diagnostic_log.dart` |
| `flutter/lib/features/checkin/checkin_page.dart:19` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/features/checkin/checkin_page.dart:20` | `flutter/lib/application/platform_actions.dart` |
| `flutter/lib/features/checkin/checkin_page.dart:10` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/checkin/checkin_page.dart:5` | `flutter/lib/shared/checkin_sessions.dart` |
| `flutter/lib/features/checkin/checkin_page.dart:6` | `flutter/lib/shared/checkin_visibility.dart` |
| `flutter/lib/features/checkin/checkin_page.dart:24` | `flutter/lib/shared/course_visibility.dart` |
| `flutter/lib/features/checkin/checkin_page.dart:7` | `flutter/lib/shared/reminder_rules.dart` |
| `flutter/lib/features/checkin/checkin_page.dart:8` | `flutter/lib/shared/reminders.dart` |
| `flutter/lib/features/checkin/checkin_page.dart:21` | `flutter/lib/shared/school_timestamp.dart` |
| `flutter/lib/features/checkin/checkin_page.dart:22` | `flutter/lib/shared/today_time.dart` |
| `flutter/lib/features/checkin/checkin_page.dart:11` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/checkin/checkin_page.dart:25` | `flutter/lib/widgets/course_range_page.dart` |
| `flutter/lib/features/checkin/checkin_page.dart:16` | `flutter/lib/widgets/ginkgo_modal_sheet.dart` |
| `flutter/lib/features/checkin/checkin_page.dart:12` | `flutter/lib/widgets/ginkgo_visuals.dart` |
| `flutter/lib/features/checkin/checkin_page.dart:17` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/checkin/checkin_qr_render.dart:6` | `flutter/lib/application/checkin_qr.dart` |
| `flutter/lib/features/checkin/checkin_qr_render.dart:7` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/checkin/checkin_qr_render.dart:8` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/checkin/checkin_qr_render.dart:9` | `flutter/lib/shared/school_timestamp.dart` |
| `flutter/lib/features/checkin/checkin_qr_render.dart:10` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/checkin/checkin_qr_sheet.dart:5` | `flutter/lib/application/checkin_qr.dart` |
| `flutter/lib/features/checkin/checkin_qr_sheet.dart:6` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/checkin/checkin_qr_sheet.dart:7` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/features/checkin/checkin_qr_sheet.dart:8` | `flutter/lib/application/platform_actions.dart` |
| `flutter/lib/features/checkin/checkin_qr_sheet.dart:9` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/checkin/checkin_qr_sheet.dart:11` | `flutter/lib/shared/school_timestamp.dart` |
| `flutter/lib/features/checkin/checkin_qr_sheet.dart:12` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/checkin/checkin_widgets.dart:7` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/checkin/checkin_widgets.dart:3` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/checkin/checkin_widgets.dart:6` | `flutter/lib/shared/school_timestamp.dart` |
| `flutter/lib/features/checkin/checkin_widgets.dart:4` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/checkin/checkin_widgets.dart:5` | `flutter/lib/widgets/ginkgo_visuals.dart` |
| `flutter/lib/features/classroom/classroom_detail.dart:3` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/classroom/classroom_detail.dart:4` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/classroom/classroom_detail.dart:6` | `flutter/lib/widgets/feature_intro.dart` |
| `flutter/lib/features/classroom/classroom_models.dart:1` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/classroom/classroom_page.dart:6` | `flutter/lib/application/collection_window.dart` |
| `flutter/lib/features/classroom/classroom_page.dart:7` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/classroom/classroom_page.dart:9` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/features/classroom/classroom_page.dart:8` | `flutter/lib/features/academic/rules_page.dart` |
| `flutter/lib/features/classroom/classroom_page.dart:10` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/classroom/classroom_page.dart:11` | `flutter/lib/widgets/collection_toolbar.dart` |
| `flutter/lib/features/classroom/classroom_page.dart:13` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/classroom/classroom_page.dart:12` | `flutter/lib/widgets/long_page_scroll.dart` |
| `flutter/lib/features/classroom/classroom_results.dart:3` | `flutter/lib/application/collection_window.dart` |
| `flutter/lib/features/classroom/classroom_results.dart:4` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/classroom/classroom_sections.dart:3` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/classroom/classroom_sections.dart:4` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/classroom/classroom_sections.dart:5` | `flutter/lib/shared/school_timestamp.dart` |
| `flutter/lib/features/classroom/classroom_sections.dart:6` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/classroom/classroom_status.dart:3` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/classroom/classroom_status.dart:4` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/classroom/classroom_status.dart:5` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/classroom/classroom_widgets.dart:3` | `flutter/lib/application/collection_window.dart` |
| `flutter/lib/features/classroom/classroom_widgets.dart:4` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/classroom/classroom_widgets.dart:5` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/classroom/classroom_widgets.dart:6` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/classroom/classroom_widgets.dart:7` | `flutter/lib/widgets/collection_toolbar.dart` |
| `flutter/lib/features/cloud_print/cloud_print_controller.dart:5` | `flutter/lib/application/cloud_print.dart` |
| `flutter/lib/features/cloud_print/cloud_print_controller.dart:6` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/cloud_print/cloud_print_controller.dart:7` | `flutter/lib/application/delete_journal.dart` |
| `flutter/lib/features/cloud_print/cloud_print_controller.dart:8` | `flutter/lib/application/pending_deletes.dart` |
| `flutter/lib/features/cloud_print/cloud_print_controller.dart:10` | `flutter/lib/application/safe_change_notifier.dart` |
| `flutter/lib/features/cloud_print/cloud_print_controller.dart:9` | `flutter/lib/application/session_memory_cache.dart` |
| `flutter/lib/features/cloud_print/cloud_print_controller.dart:11` | `flutter/lib/application/upload_file.dart` |
| `flutter/lib/features/cloud_print/cloud_print_page.dart:6` | `flutter/lib/application/cloud_print.dart` |
| `flutter/lib/features/cloud_print/cloud_print_page.dart:7` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/features/cloud_print/cloud_print_page.dart:9` | `flutter/lib/application/platform_actions.dart` |
| `flutter/lib/features/cloud_print/cloud_print_page.dart:10` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/cloud_print/cloud_print_page.dart:16` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/cloud_print/cloud_print_page.dart:17` | `flutter/lib/widgets/desktop_content_frame.dart` |
| `flutter/lib/features/cloud_print/cloud_print_page.dart:18` | `flutter/lib/widgets/ginkgo_visuals.dart` |
| `flutter/lib/features/cloud_print/cloud_print_page.dart:19` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/cloud_print/cloud_print_page.dart:20` | `flutter/lib/widgets/mutation_dialog.dart` |
| `flutter/lib/features/cloud_print/cloud_print_page.dart:21` | `flutter/lib/widgets/school_links.dart` |
| `flutter/lib/features/cloud_print/cloud_print_preview_sheet.dart:6` | `flutter/lib/application/cloud_print.dart` |
| `flutter/lib/features/cloud_print/cloud_print_preview_sheet.dart:7` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/cloud_print/cloud_print_preview_sheet.dart:8` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/cloud_print/cloud_print_preview_sheet.dart:10` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/cloud_print/cloud_print_preview_sheet.dart:11` | `flutter/lib/widgets/ginkgo_modal_sheet.dart` |
| `flutter/lib/features/cloud_print/cloud_print_preview_sheet.dart:12` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/cloud_print/cloud_print_queue_section.dart:3` | `flutter/lib/application/cloud_print.dart` |
| `flutter/lib/features/cloud_print/cloud_print_queue_section.dart:4` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/cloud_print/cloud_print_queue_section.dart:6` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/cloud_print/cloud_print_queue_section.dart:7` | `flutter/lib/widgets/ginkgo_visuals.dart` |
| `flutter/lib/features/cloud_print/cloud_print_queue_section.dart:8` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/cloud_print/cloud_print_queue_section.dart:9` | `flutter/lib/widgets/metric_kit/metric_hero_card.dart` |
| `flutter/lib/features/cloud_print/cloud_print_stations_section.dart:3` | `flutter/lib/application/cloud_print.dart` |
| `flutter/lib/features/cloud_print/cloud_print_stations_section.dart:4` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/cloud_print/cloud_print_stations_section.dart:6` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/cloud_print/cloud_print_stations_section.dart:7` | `flutter/lib/widgets/ginkgo_visuals.dart` |
| `flutter/lib/features/cloud_print/cloud_print_stations_section.dart:8` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/cloud_print/cloud_print_stations_section.dart:9` | `flutter/lib/widgets/metric_kit/metric_hero_card.dart` |
| `flutter/lib/features/cloud_print/cloud_print_upload_section.dart:3` | `flutter/lib/application/cloud_print.dart` |
| `flutter/lib/features/cloud_print/cloud_print_upload_section.dart:4` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/cloud_print/cloud_print_upload_section.dart:7` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/cloud_print/cloud_print_upload_section.dart:8` | `flutter/lib/widgets/ginkgo_visuals.dart` |
| `flutter/lib/features/cloud_print/cloud_print_upload_section.dart:9` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/cloud_print/cloud_print_upload_widgets.dart:4` | `flutter/lib/application/cloud_print.dart` |
| `flutter/lib/features/cloud_print/cloud_print_upload_widgets.dart:5` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/cloud_print/cloud_print_upload_widgets.dart:7` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/cloud_print/cloud_print_upload_widgets.dart:8` | `flutter/lib/widgets/ginkgo_visuals.dart` |
| `flutter/lib/features/evaluation/evaluation_page.dart:3` | `flutter/lib/application/evaluation.dart` |
| `flutter/lib/features/evaluation/evaluation_page.dart:4` | `flutter/lib/application/failure_code.dart` |
| `flutter/lib/features/evaluation/evaluation_page.dart:5` | `flutter/lib/application/student_service_links.dart` |
| `flutter/lib/features/evaluation/evaluation_page.dart:6` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/evaluation/evaluation_page.dart:7` | `flutter/lib/shared/school_timestamp.dart` |
| `flutter/lib/features/evaluation/evaluation_page.dart:8` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/evaluation/evaluation_page.dart:9` | `flutter/lib/widgets/ginkgo_visuals.dart` |
| `flutter/lib/features/evaluation/evaluation_page.dart:10` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/evaluation/evaluation_page.dart:11` | `flutter/lib/widgets/metric_kit/metric_kit.dart` |
| `flutter/lib/features/evaluation/evaluation_page.dart:12` | `flutter/lib/widgets/school_links.dart` |
| `flutter/lib/features/evaluation/evaluation_page.dart:13` | `flutter/lib/widgets/sensitive_balance_chrome.dart` |
| `flutter/lib/features/exercise/exercise_page.dart:2` | `flutter/lib/application/exercise.dart` |
| `flutter/lib/features/exercise/exercise_page.dart:3` | `flutter/lib/application/failure_code.dart` |
| `flutter/lib/features/exercise/exercise_page.dart:4` | `flutter/lib/application/refresh_section.dart` |
| `flutter/lib/features/exercise/exercise_page.dart:5` | `flutter/lib/application/student_service_links.dart` |
| `flutter/lib/features/exercise/exercise_page.dart:6` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/exercise/exercise_page.dart:7` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/exercise/exercise_page.dart:8` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/exercise/exercise_page.dart:9` | `flutter/lib/widgets/metric_kit/metric_kit.dart` |
| `flutter/lib/features/exercise/exercise_page.dart:10` | `flutter/lib/widgets/school_links.dart` |
| `flutter/lib/features/finance/finance_page.dart:6` | `flutter/lib/application/collection_window.dart` |
| `flutter/lib/features/finance/finance_page.dart:7` | `flutter/lib/application/failure_code.dart` |
| `flutter/lib/features/finance/finance_page.dart:8` | `flutter/lib/application/finance.dart` |
| `flutter/lib/features/finance/finance_page.dart:9` | `flutter/lib/application/session_memory_cache.dart` |
| `flutter/lib/features/finance/finance_page.dart:10` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/finance/finance_page.dart:11` | `flutter/lib/shared/app_preferences.dart` |
| `flutter/lib/features/finance/finance_page.dart:12` | `flutter/lib/shared/currency_format.dart` |
| `flutter/lib/features/finance/finance_page.dart:13` | `flutter/lib/shared/school_timestamp.dart` |
| `flutter/lib/features/finance/finance_page.dart:14` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/finance/finance_page.dart:15` | `flutter/lib/widgets/collection_toolbar.dart` |
| `flutter/lib/features/finance/finance_page.dart:16` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/finance/finance_page.dart:17` | `flutter/lib/widgets/metric_kit/metric_kit.dart` |
| `flutter/lib/features/finance/finance_page.dart:18` | `flutter/lib/widgets/sensitive_balance_chrome.dart` |
| `flutter/lib/features/finance/finance_visuals.dart:3` | `flutter/lib/application/finance.dart` |
| `flutter/lib/features/finance/finance_visuals.dart:4` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/finance/finance_visuals.dart:5` | `flutter/lib/shared/currency_format.dart` |
| `flutter/lib/features/finance/finance_visuals.dart:6` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/finance/finance_visuals.dart:7` | `flutter/lib/widgets/metric_kit/metric_kit.dart` |
| `flutter/lib/features/grades/grade_simulator_panel.dart:4` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/grades/grade_simulator_panel.dart:5` | `flutter/lib/application/grade_simulator.dart` |
| `flutter/lib/features/grades/grade_simulator_panel.dart:6` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/grades/grade_simulator_panel.dart:7` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/grades/grades_course_widgets.dart:3` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/grades/grades_course_widgets.dart:4` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/grades/grades_course_widgets.dart:5` | `flutter/lib/widgets/academic_widgets.dart` |
| `flutter/lib/features/grades/grades_course_widgets.dart:6` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/grades/grades_course_widgets.dart:7` | `flutter/lib/widgets/metric_kit/metric_kit.dart` |
| `flutter/lib/features/grades/grades_course_widgets.dart:8` | `flutter/lib/widgets/press_feedback.dart` |
| `flutter/lib/features/grades/grades_desktop_table.dart:3` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/grades/grades_desktop_table.dart:4` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/grades/grades_desktop_table.dart:5` | `flutter/lib/widgets/academic_widgets.dart` |
| `flutter/lib/features/grades/grades_desktop_table.dart:6` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/grades/grades_desktop_table.dart:7` | `flutter/lib/widgets/feature_intro.dart` |
| `flutter/lib/features/grades/grades_page.dart:4` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/grades/grades_page.dart:5` | `flutter/lib/application/grade_baseline.dart` |
| `flutter/lib/features/grades/grades_page.dart:6` | `flutter/lib/application/grade_simulator.dart` |
| `flutter/lib/features/grades/grades_page.dart:7` | `flutter/lib/application/local_feature_store.dart` |
| `flutter/lib/features/grades/grades_page.dart:8` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/features/grades/grades_page.dart:9` | `flutter/lib/application/session_memory_cache.dart` |
| `flutter/lib/features/grades/grades_page.dart:10` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/grades/grades_page.dart:15` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/grades/grades_page.dart:16` | `flutter/lib/widgets/desktop_content_frame.dart` |
| `flutter/lib/features/grades/grades_page.dart:17` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/grades/grades_page.dart:18` | `flutter/lib/widgets/metric_kit/metric_kit.dart` |
| `flutter/lib/features/grades/grades_page.dart:19` | `flutter/lib/widgets/visual_section.dart` |
| `flutter/lib/features/grades/grades_presentation.dart:3` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/grades/grades_presentation.dart:4` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/grades/grades_presentation.dart:5` | `flutter/lib/widgets/status_chip.dart` |
| `flutter/lib/features/grades/grades_visuals.dart:5` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/grades/grades_visuals.dart:6` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/grades/grades_visuals.dart:7` | `flutter/lib/shared/school_timestamp.dart` |
| `flutter/lib/features/grades/grades_visuals.dart:8` | `flutter/lib/widgets/academic_widgets.dart` |
| `flutter/lib/features/grades/grades_visuals.dart:9` | `flutter/lib/widgets/metric_kit/metric_kit.dart` |
| `flutter/lib/features/grades/grades_visuals.dart:10` | `flutter/lib/widgets/status_chip.dart` |
| `flutter/lib/features/graduate/graduate_course_controls.dart:3` | `flutter/lib/application/graduate.dart` |
| `flutter/lib/features/graduate/graduate_course_controls.dart:4` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/graduate/graduate_course_controls.dart:5` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/graduate/graduate_course_widgets.dart:3` | `flutter/lib/application/graduate.dart` |
| `flutter/lib/features/graduate/graduate_course_widgets.dart:4` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/graduate/graduate_course_widgets.dart:5` | `flutter/lib/widgets/academic_widgets.dart` |
| `flutter/lib/features/graduate/graduate_course_widgets.dart:6` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/graduate/graduate_course_widgets.dart:7` | `flutter/lib/widgets/metric_kit/metric_kit.dart` |
| `flutter/lib/features/graduate/graduate_course_widgets.dart:8` | `flutter/lib/widgets/press_feedback.dart` |
| `flutter/lib/features/graduate/graduate_course_widgets.dart:9` | `flutter/lib/widgets/spoc_visuals.dart` |
| `flutter/lib/features/graduate/graduate_credit_map_page.dart:5` | `flutter/lib/application/graduate_credit_map.dart` |
| `flutter/lib/features/graduate/graduate_credit_map_page.dart:6` | `flutter/lib/application/refresh_section.dart` |
| `flutter/lib/features/graduate/graduate_credit_map_page.dart:7` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/graduate/graduate_credit_map_page.dart:8` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/graduate/graduate_credit_map_page.dart:9` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/graduate/graduate_credit_map_page.dart:10` | `flutter/lib/widgets/visual_section.dart` |
| `flutter/lib/features/graduate/graduate_credit_map_widgets.dart:3` | `flutter/lib/application/graduate_credit_map.dart` |
| `flutter/lib/features/graduate/graduate_credit_map_widgets.dart:4` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/graduate/graduate_credit_map_widgets.dart:5` | `flutter/lib/widgets/academic_widgets.dart` |
| `flutter/lib/features/graduate/graduate_credit_map_widgets.dart:6` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/graduate/graduate_credit_map_widgets.dart:7` | `flutter/lib/widgets/metric_kit/metric_kit.dart` |
| `flutter/lib/features/graduate/graduate_page.dart:3` | `flutter/lib/application/graduate.dart` |
| `flutter/lib/features/graduate/graduate_page.dart:4` | `flutter/lib/application/graduate_credit_map.dart` |
| `flutter/lib/features/graduate/graduate_page.dart:5` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/features/graduate/graduate_page.dart:6` | `flutter/lib/application/refresh_section.dart` |
| `flutter/lib/features/graduate/graduate_page.dart:7` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/graduate/graduate_page.dart:8` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/graduate/graduate_page.dart:9` | `flutter/lib/widgets/desktop_content_frame.dart` |
| `flutter/lib/features/graduate/graduate_page.dart:10` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/graduate/graduate_page.dart:11` | `flutter/lib/widgets/long_page_scroll.dart` |
| `flutter/lib/features/graduate/graduate_page.dart:12` | `flutter/lib/widgets/visual_section.dart` |
| `flutter/lib/features/graduate/graduate_presentation.dart:3` | `flutter/lib/application/graduate.dart` |
| `flutter/lib/features/graduate/graduate_presentation.dart:4` | `flutter/lib/application/graduate_credit_map.dart` |
| `flutter/lib/features/graduate/graduate_profile_view.dart:3` | `flutter/lib/application/graduate.dart` |
| `flutter/lib/features/graduate/graduate_profile_view.dart:4` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/graduate/graduate_profile_view.dart:5` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/graduate/graduate_profile_view.dart:6` | `flutter/lib/widgets/ginkgo_visuals.dart` |
| `flutter/lib/features/graduate/graduate_profile_view.dart:7` | `flutter/lib/widgets/metric_kit/metric_kit.dart` |
| `flutter/lib/features/graduate/graduate_profile_view.dart:8` | `flutter/lib/widgets/spoc_visuals.dart` |
| `flutter/lib/features/graduate/graduate_profile_view.dart:9` | `flutter/lib/widgets/visual_section.dart` |
| `flutter/lib/features/graduate/graduate_sections.dart:3` | `flutter/lib/application/graduate.dart` |
| `flutter/lib/features/graduate/graduate_sections.dart:4` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/graduate/graduate_sections.dart:5` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/graduate/graduate_sections.dart:6` | `flutter/lib/widgets/feature_intro.dart` |
| `flutter/lib/features/graduate/graduate_sections.dart:7` | `flutter/lib/widgets/ginkgo_visuals.dart` |
| `flutter/lib/features/graduate/graduate_sections.dart:8` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/graduate/graduate_sections.dart:9` | `flutter/lib/widgets/spoc_visuals.dart` |
| `flutter/lib/features/graduate/graduate_widgets.dart:3` | `flutter/lib/application/graduate.dart` |
| `flutter/lib/features/graduate/graduate_widgets.dart:4` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/graduate/graduate_widgets.dart:5` | `flutter/lib/widgets/academic_widgets.dart` |
| `flutter/lib/features/graduate/graduate_widgets.dart:6` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/graduate/graduate_widgets.dart:7` | `flutter/lib/widgets/metric_kit/metric_kit.dart` |
| `flutter/lib/features/homework/homework_detail_page.dart:3` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/homework/homework_detail_page.dart:4` | `flutter/lib/application/homework_files.dart` |
| `flutter/lib/features/homework/homework_detail_page.dart:5` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/features/homework/homework_detail_page.dart:6` | `flutter/lib/application/platform_actions.dart` |
| `flutter/lib/features/homework/homework_detail_page.dart:7` | `flutter/lib/application/refresh_section.dart` |
| `flutter/lib/features/homework/homework_detail_page.dart:8` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/homework/homework_detail_page.dart:11` | `flutter/lib/shared/homework_projection.dart` |
| `flutter/lib/features/homework/homework_detail_page.dart:12` | `flutter/lib/shared/school_clock_state.dart` |
| `flutter/lib/features/homework/homework_detail_page.dart:13` | `flutter/lib/shared/today_time.dart` |
| `flutter/lib/features/homework/homework_detail_page.dart:14` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/homework/homework_detail_page.dart:15` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/homework/homework_detail_page.dart:16` | `flutter/lib/widgets/metric_kit/metric_kit.dart` |
| `flutter/lib/features/homework/homework_detail_page.dart:17` | `flutter/lib/widgets/school_links.dart` |
| `flutter/lib/features/homework/homework_detail_page.dart:18` | `flutter/lib/widgets/spoc_visuals.dart` |
| `flutter/lib/features/homework/homework_detail_sections.dart:3` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/homework/homework_detail_sections.dart:4` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/homework/homework_detail_sections.dart:6` | `flutter/lib/shared/homework_projection.dart` |
| `flutter/lib/features/homework/homework_detail_sections.dart:7` | `flutter/lib/shared/school_timestamp.dart` |
| `flutter/lib/features/homework/homework_detail_sections.dart:8` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/homework/homework_detail_sections.dart:9` | `flutter/lib/widgets/ginkgo_visuals.dart` |
| `flutter/lib/features/homework/homework_detail_sections.dart:10` | `flutter/lib/widgets/spoc_visuals.dart` |
| `flutter/lib/features/homework/homework_detail_sections.dart:11` | `flutter/lib/widgets/visual_section.dart` |
| `flutter/lib/features/homework/homework_files_panel.dart:3` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/homework/homework_files_panel.dart:4` | `flutter/lib/application/file_actions.dart` |
| `flutter/lib/features/homework/homework_files_panel.dart:5` | `flutter/lib/application/homework_files.dart` |
| `flutter/lib/features/homework/homework_files_panel.dart:6` | `flutter/lib/application/upload_file.dart` |
| `flutter/lib/features/homework/homework_files_panel.dart:7` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/homework/homework_files_panel.dart:8` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/homework/homework_files_panel.dart:9` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/homework/homework_files_panel.dart:10` | `flutter/lib/widgets/metric_kit/metric_kit.dart` |
| `flutter/lib/features/homework/homework_files_panel.dart:11` | `flutter/lib/widgets/visual_section.dart` |
| `flutter/lib/features/homework/homework_files_widgets.dart:3` | `flutter/lib/application/homework_files.dart` |
| `flutter/lib/features/homework/homework_files_widgets.dart:4` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/homework/homework_files_widgets.dart:5` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/homework/homework_files_widgets.dart:6` | `flutter/lib/widgets/ginkgo_visuals.dart` |
| `flutter/lib/features/homework/homework_files_widgets.dart:7` | `flutter/lib/widgets/spoc_visuals.dart` |
| `flutter/lib/features/homework/homework_list_entries.dart:3` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/homework/homework_list_entries.dart:4` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/homework/homework_list_entries.dart:5` | `flutter/lib/shared/homework_projection.dart` |
| `flutter/lib/features/homework/homework_list_entries.dart:6` | `flutter/lib/shared/today_time.dart` |
| `flutter/lib/features/homework/homework_list_entries.dart:7` | `flutter/lib/widgets/spoc_visuals.dart` |
| `flutter/lib/features/homework/homework_list_slivers.dart:3` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/homework/homework_list_slivers.dart:4` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/features/homework/homework_list_slivers.dart:5` | `flutter/lib/application/platform_actions.dart` |
| `flutter/lib/features/homework/homework_list_slivers.dart:6` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/homework/homework_list_slivers.dart:10` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/homework/homework_list_slivers.dart:11` | `flutter/lib/widgets/desktop_feedback.dart` |
| `flutter/lib/features/homework/homework_list_slivers.dart:12` | `flutter/lib/widgets/ginkgo_visuals.dart` |
| `flutter/lib/features/homework/homework_list_slivers.dart:13` | `flutter/lib/widgets/visual_section.dart` |
| `flutter/lib/features/homework/homework_page.dart:4` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/homework/homework_page.dart:5` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/features/homework/homework_page.dart:6` | `flutter/lib/application/platform_actions.dart` |
| `flutter/lib/features/homework/homework_page.dart:7` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/homework/homework_page.dart:11` | `flutter/lib/shared/course_visibility.dart` |
| `flutter/lib/features/homework/homework_page.dart:12` | `flutter/lib/shared/homework_feed.dart` |
| `flutter/lib/features/homework/homework_page.dart:13` | `flutter/lib/shared/homework_projection.dart` |
| `flutter/lib/features/homework/homework_page.dart:14` | `flutter/lib/shared/query_cache_scope.dart` |
| `flutter/lib/features/homework/homework_page.dart:15` | `flutter/lib/shared/school_clock_state.dart` |
| `flutter/lib/features/homework/homework_page.dart:16` | `flutter/lib/shared/today_time.dart` |
| `flutter/lib/features/homework/homework_page.dart:17` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/homework/homework_page.dart:18` | `flutter/lib/widgets/course_range_page.dart` |
| `flutter/lib/features/homework/homework_page.dart:19` | `flutter/lib/widgets/desktop_content_frame.dart` |
| `flutter/lib/features/homework/homework_page.dart:20` | `flutter/lib/widgets/desktop_split_pane.dart` |
| `flutter/lib/features/homework/homework_page.dart:21` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/homework/homework_page.dart:22` | `flutter/lib/widgets/metric_kit/metric_kit.dart` |
| `flutter/lib/features/homework/homework_visuals.dart:3` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/homework/homework_visuals.dart:4` | `flutter/lib/shared/school_timestamp.dart` |
| `flutter/lib/features/homework/homework_visuals.dart:5` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/homework/homework_visuals.dart:6` | `flutter/lib/widgets/metric_kit/metric_kit.dart` |
| `flutter/lib/features/homework/homework_widgets.dart:3` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/homework/homework_widgets.dart:4` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/homework/homework_widgets.dart:5` | `flutter/lib/shared/homework_projection.dart` |
| `flutter/lib/features/homework/homework_widgets.dart:6` | `flutter/lib/shared/school_timestamp.dart` |
| `flutter/lib/features/homework/homework_widgets.dart:7` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/homework/homework_widgets.dart:8` | `flutter/lib/widgets/ginkgo_visuals.dart` |
| `flutter/lib/features/homework/homework_widgets.dart:9` | `flutter/lib/widgets/spoc_visuals.dart` |
| `flutter/lib/features/learning/learning_announcement_page.dart:3` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/learning/learning_announcement_page.dart:4` | `flutter/lib/application/learning_file_actions.dart` |
| `flutter/lib/features/learning/learning_announcement_page.dart:5` | `flutter/lib/application/learning_ports.dart` |
| `flutter/lib/features/learning/learning_announcement_page.dart:6` | `flutter/lib/application/refresh_section.dart` |
| `flutter/lib/features/learning/learning_announcement_page.dart:7` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/learning/learning_announcement_page.dart:8` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/learning/learning_announcement_page.dart:9` | `flutter/lib/widgets/desktop_content_frame.dart` |
| `flutter/lib/features/learning/learning_announcement_page.dart:10` | `flutter/lib/widgets/ginkgo_visuals.dart` |
| `flutter/lib/features/learning/learning_announcement_page.dart:11` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/learning/learning_announcement_page.dart:12` | `flutter/lib/widgets/spoc_visuals.dart` |
| `flutter/lib/features/learning/learning_announcement_page.dart:13` | `flutter/lib/widgets/visual_section.dart` |
| `flutter/lib/features/learning/learning_cards.dart:3` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/learning/learning_cards.dart:4` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/learning/learning_cards.dart:5` | `flutter/lib/shared/school_timestamp.dart` |
| `flutter/lib/features/learning/learning_cards.dart:6` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/learning/learning_cards.dart:7` | `flutter/lib/widgets/ginkgo_visuals.dart` |
| `flutter/lib/features/learning/learning_cards.dart:8` | `flutter/lib/widgets/metric_kit/metric_kit.dart` |
| `flutter/lib/features/learning/learning_cards.dart:9` | `flutter/lib/widgets/press_feedback.dart` |
| `flutter/lib/features/learning/learning_cards.dart:10` | `flutter/lib/widgets/spoc_visuals.dart` |
| `flutter/lib/features/learning/learning_course_page.dart:3` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/learning/learning_course_page.dart:4` | `flutter/lib/application/learning.dart` |
| `flutter/lib/features/learning/learning_course_page.dart:5` | `flutter/lib/application/learning_context.dart` |
| `flutter/lib/features/learning/learning_course_page.dart:6` | `flutter/lib/application/learning_file_actions.dart` |
| `flutter/lib/features/learning/learning_course_page.dart:7` | `flutter/lib/application/learning_ports.dart` |
| `flutter/lib/features/learning/learning_course_page.dart:8` | `flutter/lib/application/refresh_section.dart` |
| `flutter/lib/features/learning/learning_course_page.dart:9` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/learning/learning_course_page.dart:10` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/learning/learning_course_page.dart:11` | `flutter/lib/widgets/desktop_content_frame.dart` |
| `flutter/lib/features/learning/learning_course_page.dart:12` | `flutter/lib/widgets/school_links.dart` |
| `flutter/lib/features/learning/learning_course_page.dart:13` | `flutter/lib/widgets/spoc_visuals.dart` |
| `flutter/lib/features/learning/learning_course_page.dart:14` | `flutter/lib/widgets/visual_section.dart` |
| `flutter/lib/features/learning/learning_course_tabs.dart:3` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/learning/learning_course_tabs.dart:4` | `flutter/lib/application/learning.dart` |
| `flutter/lib/features/learning/learning_course_tabs.dart:5` | `flutter/lib/application/refresh_section.dart` |
| `flutter/lib/features/learning/learning_course_tabs.dart:6` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/learning/learning_course_tabs.dart:7` | `flutter/lib/widgets/visual_section.dart` |
| `flutter/lib/features/learning/learning_page.dart:3` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/learning/learning_page.dart:4` | `flutter/lib/application/learning.dart` |
| `flutter/lib/features/learning/learning_page.dart:5` | `flutter/lib/application/learning_ports.dart` |
| `flutter/lib/features/learning/learning_page.dart:6` | `flutter/lib/application/platform_actions.dart` |
| `flutter/lib/features/learning/learning_page.dart:7` | `flutter/lib/application/refresh_section.dart` |
| `flutter/lib/features/learning/learning_page.dart:8` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/learning/learning_page.dart:9` | `flutter/lib/shared/school_timestamp.dart` |
| `flutter/lib/features/learning/learning_page.dart:10` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/learning/learning_page.dart:11` | `flutter/lib/widgets/desktop_content_frame.dart` |
| `flutter/lib/features/learning/learning_page.dart:12` | `flutter/lib/widgets/ginkgo_visuals.dart` |
| `flutter/lib/features/learning/learning_page.dart:13` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/learning/learning_page.dart:14` | `flutter/lib/widgets/visual_section.dart` |
| `flutter/lib/features/learning/learning_resource_section.dart:3` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/learning/learning_resource_section.dart:4` | `flutter/lib/application/learning.dart` |
| `flutter/lib/features/learning/learning_resource_section.dart:5` | `flutter/lib/application/learning_file_actions.dart` |
| `flutter/lib/features/learning/learning_resource_section.dart:6` | `flutter/lib/application/refresh_section.dart` |
| `flutter/lib/features/learning/learning_resource_section.dart:7` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/learning/learning_resource_section.dart:8` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/learning/learning_resource_section.dart:9` | `flutter/lib/widgets/ginkgo_visuals.dart` |
| `flutter/lib/features/learning/learning_resource_section.dart:10` | `flutter/lib/widgets/metric_kit/metric_kit.dart` |
| `flutter/lib/features/learning/learning_resource_section.dart:11` | `flutter/lib/widgets/spoc_visuals.dart` |
| `flutter/lib/features/learning/learning_resource_section.dart:12` | `flutter/lib/widgets/visual_section.dart` |
| `flutter/lib/features/learning/learning_snapshots_page.dart:4` | `flutter/lib/application/query_snapshots.dart` |
| `flutter/lib/features/learning/learning_snapshots_page.dart:6` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/learning/learning_snapshots_page.dart:5` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/learning/learning_snapshots_page.dart:1` | `flutter/lib/widgets/maintenance_scaffold.dart` |
| `flutter/lib/features/learning/learning_widgets.dart:3` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/learning/learning_widgets.dart:4` | `flutter/lib/application/learning.dart` |
| `flutter/lib/features/learning/learning_widgets.dart:5` | `flutter/lib/application/learning_file_actions.dart` |
| `flutter/lib/features/learning/learning_widgets.dart:6` | `flutter/lib/application/refresh_section.dart` |
| `flutter/lib/features/learning/learning_widgets.dart:7` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/learning/learning_widgets.dart:8` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/learning/learning_widgets.dart:9` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/library/library_action_grid.dart:3` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/library/library_action_grid.dart:4` | `flutter/lib/widgets/ginkgo_visuals.dart` |
| `flutter/lib/features/library/library_area_page.dart:10` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/library/library_area_page.dart:5` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/features/library/library_area_page.dart:13` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/library/library_area_page.dart:6` | `flutter/lib/shared/app_preferences.dart` |
| `flutter/lib/features/library/library_area_page.dart:7` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/library/library_area_page.dart:8` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/library/library_area_page.dart:9` | `flutter/lib/widgets/resource_meter.dart` |
| `flutter/lib/features/library/library_books_page.dart:9` | `flutter/lib/application/library_books.dart` |
| `flutter/lib/features/library/library_books_page.dart:3` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/features/library/library_books_page.dart:4` | `flutter/lib/application/qr_scanner.dart` |
| `flutter/lib/features/library/library_books_page.dart:15` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/library/library_books_page.dart:5` | `flutter/lib/shared/isbn.dart` |
| `flutter/lib/features/library/library_books_page.dart:6` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/library/library_books_page.dart:7` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/library/library_cards.dart:3` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/library/library_cards.dart:9` | `flutter/lib/application/library_books.dart` |
| `flutter/lib/features/library/library_cards.dart:8` | `flutter/lib/application/library_holdings.dart` |
| `flutter/lib/features/library/library_cards.dart:4` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/library/library_cards.dart:5` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/library/library_cards.dart:6` | `flutter/lib/widgets/reservation_widgets.dart` |
| `flutter/lib/features/library/library_controller.dart:5` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/library/library_controller.dart:4` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/features/library/library_controller.dart:6` | `flutter/lib/application/read_deadline.dart` |
| `flutter/lib/features/library/library_controller.dart:7` | `flutter/lib/application/safe_change_notifier.dart` |
| `flutter/lib/features/library/library_controller.dart:3` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/library/library_controls.dart:3` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/library/library_controls.dart:4` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/library/library_history_page.dart:6` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/library/library_history_page.dart:5` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/features/library/library_history_page.dart:10` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/library/library_history_page.dart:3` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/library/library_history_page.dart:4` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/library/library_holdings_page.dart:7` | `flutter/lib/application/library_holdings.dart` |
| `flutter/lib/features/library/library_holdings_page.dart:3` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/features/library/library_holdings_page.dart:4` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/library/library_holdings_page.dart:5` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/library/library_loans_page.dart:6` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/library/library_loans_page.dart:7` | `flutter/lib/application/library_loans.dart` |
| `flutter/lib/features/library/library_loans_page.dart:8` | `flutter/lib/application/session_memory_cache.dart` |
| `flutter/lib/features/library/library_loans_page.dart:13` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/library/library_loans_page.dart:9` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/library/library_loans_page.dart:10` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/library/library_loans_page.dart:4` | `flutter/lib/widgets/school_links.dart` |
| `flutter/lib/features/library/library_page.dart:10` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/library/library_page.dart:3` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/features/library/library_page.dart:4` | `flutter/lib/application/platform_actions.dart` |
| `flutter/lib/features/library/library_page.dart:5` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/library/library_page.dart:11` | `flutter/lib/shared/app_preferences.dart` |
| `flutter/lib/features/library/library_page.dart:6` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/library/library_page.dart:7` | `flutter/lib/widgets/ginkgo_visuals.dart` |
| `flutter/lib/features/library/library_page.dart:8` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/library/library_page.dart:9` | `flutter/lib/widgets/mutation_dialog.dart` |
| `flutter/lib/features/library/library_scan_flow.dart:5` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/library/library_scan_flow.dart:6` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/features/library/library_scan_flow.dart:7` | `flutter/lib/application/qr_scanner.dart` |
| `flutter/lib/features/library/library_scan_flow.dart:12` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/library/library_scan_flow.dart:13` | `flutter/lib/widgets/ginkgo_modal_sheet.dart` |
| `flutter/lib/features/library/library_scan_flow.dart:14` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/library/library_scan_sheet.dart:5` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/library/library_scan_sheet.dart:6` | `flutter/lib/application/failure_message.dart` |
| `flutter/lib/features/library/library_scan_sheet.dart:7` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/features/library/library_scan_sheet.dart:11` | `flutter/lib/widgets/mutation_dialog.dart` |
| `flutter/lib/features/library/library_scan_widgets.dart:3` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/library/library_scan_widgets.dart:4` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/library/library_scan_widgets.dart:6` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/library/library_scan_widgets.dart:7` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/library/library_scan_widgets.dart:8` | `flutter/lib/widgets/reservation_widgets.dart` |
| `flutter/lib/features/library/library_seat_page.dart:6` | `flutter/lib/application/collection_window.dart` |
| `flutter/lib/features/library/library_seat_page.dart:11` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/library/library_seat_page.dart:9` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/features/library/library_seat_page.dart:8` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/library/library_seat_page.dart:3` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/library/library_seat_page.dart:7` | `flutter/lib/widgets/collection_toolbar.dart` |
| `flutter/lib/features/library/library_seat_page.dart:4` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/library/library_seat_page.dart:5` | `flutter/lib/widgets/long_page_scroll.dart` |
| `flutter/lib/features/library/library_seat_page.dart:10` | `flutter/lib/widgets/mutation_dialog.dart` |
| `flutter/lib/features/library/library_slot_page.dart:8` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/library/library_slot_page.dart:5` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/features/library/library_slot_page.dart:11` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/library/library_slot_page.dart:6` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/library/library_slot_page.dart:7` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/library/library_stats_page.dart:3` | `flutter/lib/application/library_stats.dart` |
| `flutter/lib/features/library/library_stats_page.dart:4` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/features/library/library_stats_page.dart:5` | `flutter/lib/application/refresh_section.dart` |
| `flutter/lib/features/library/library_stats_page.dart:6` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/library/library_stats_page.dart:7` | `flutter/lib/shared/today_time.dart` |
| `flutter/lib/features/library/library_stats_page.dart:8` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/library/library_stats_page.dart:9` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/library/library_stats_page.dart:10` | `flutter/lib/widgets/metric_kit/metric_kit.dart` |
| `flutter/lib/features/library/library_stats_page.dart:11` | `flutter/lib/widgets/resource_meter.dart` |
| `flutter/lib/features/library/library_stats_page.dart:12` | `flutter/lib/widgets/sensitive_balance_chrome.dart` |
| `flutter/lib/features/library/library_venue_selection_page.dart:5` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/library/library_venue_selection_page.dart:6` | `flutter/lib/design/tokens/spacing.dart` |
| `flutter/lib/features/library/library_venue_selection_page.dart:7` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/library/library_widgets.dart:3` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/library/library_widgets.dart:4` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/library/library_widgets.dart:6` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/library/library_widgets.dart:5` | `flutter/lib/widgets/reservation_widgets.dart` |
| `flutter/lib/features/library/library_widgets.dart:7` | `flutter/lib/widgets/status_chip.dart` |
| `flutter/lib/features/network_account/network_account_page.dart:6` | `flutter/lib/application/failure_code.dart` |
| `flutter/lib/features/network_account/network_account_page.dart:7` | `flutter/lib/application/network_account.dart` |
| `flutter/lib/features/network_account/network_account_page.dart:8` | `flutter/lib/application/session_memory_cache.dart` |
| `flutter/lib/features/network_account/network_account_page.dart:9` | `flutter/lib/application/student_service_links.dart` |
| `flutter/lib/features/network_account/network_account_page.dart:10` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/network_account/network_account_page.dart:11` | `flutter/lib/shared/app_preferences.dart` |
| `flutter/lib/features/network_account/network_account_page.dart:12` | `flutter/lib/shared/currency_format.dart` |
| `flutter/lib/features/network_account/network_account_page.dart:13` | `flutter/lib/shared/school_timestamp.dart` |
| `flutter/lib/features/network_account/network_account_page.dart:14` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/network_account/network_account_page.dart:15` | `flutter/lib/widgets/ginkgo_visuals.dart` |
| `flutter/lib/features/network_account/network_account_page.dart:16` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/network_account/network_account_page.dart:17` | `flutter/lib/widgets/metric_kit/metric_kit.dart` |
| `flutter/lib/features/network_account/network_account_page.dart:18` | `flutter/lib/widgets/school_links.dart` |
| `flutter/lib/features/network_account/network_account_page.dart:19` | `flutter/lib/widgets/sensitive_balance_chrome.dart` |
| `flutter/lib/features/network_account/network_account_visuals.dart:3` | `flutter/lib/application/network_account.dart` |
| `flutter/lib/features/network_account/network_account_visuals.dart:4` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/network_account/network_account_visuals.dart:5` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/network_account/network_account_visuals.dart:6` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/network_account/network_account_visuals.dart:7` | `flutter/lib/widgets/metric_kit/metric_kit.dart` |
| `flutter/lib/features/notices/notices_page.dart:12` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/features/notices/notices_page.dart:13` | `flutter/lib/application/notice_feed.dart` |
| `flutter/lib/features/notices/notices_page.dart:14` | `flutter/lib/application/notices.dart` |
| `flutter/lib/features/notices/notices_page.dart:15` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/notices/notices_page.dart:7` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/notices/notices_page.dart:2` | `flutter/lib/widgets/date_tile.dart` |
| `flutter/lib/features/notices/notices_page.dart:8` | `flutter/lib/widgets/desktop_content_frame.dart` |
| `flutter/lib/features/notices/notices_page.dart:9` | `flutter/lib/widgets/desktop_feedback.dart` |
| `flutter/lib/features/notices/notices_page.dart:10` | `flutter/lib/widgets/desktop_split_pane.dart` |
| `flutter/lib/features/notices/notices_page.dart:4` | `flutter/lib/widgets/feature_intro.dart` |
| `flutter/lib/features/notices/notices_page.dart:3` | `flutter/lib/widgets/filter_choices.dart` |
| `flutter/lib/features/notices/notices_page.dart:11` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/notices/notices_page.dart:5` | `flutter/lib/widgets/school_links.dart` |
| `flutter/lib/features/schedule/schedule_controls.dart:4` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/schedule/schedule_controls.dart:5` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/schedule/schedule_controls.dart:6` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/schedule/schedule_controls.dart:7` | `flutter/lib/widgets/desktop_content_frame.dart` |
| `flutter/lib/features/schedule/schedule_controls.dart:8` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/schedule/schedule_course_detail.dart:3` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/schedule/schedule_course_detail.dart:4` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/schedule/schedule_course_detail.dart:5` | `flutter/lib/widgets/feature_intro.dart` |
| `flutter/lib/features/schedule/schedule_day_strip.dart:5` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/schedule/schedule_day_strip.dart:6` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/schedule/schedule_day_strip.dart:7` | `flutter/lib/widgets/press_feedback.dart` |
| `flutter/lib/features/schedule/schedule_desktop_inspector.dart:3` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/schedule/schedule_desktop_inspector.dart:4` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/schedule/schedule_desktop_inspector.dart:5` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/schedule/schedule_desktop_inspector.dart:6` | `flutter/lib/widgets/feature_intro.dart` |
| `flutter/lib/features/schedule/schedule_export_and_custom_sheets.dart:3` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/schedule/schedule_export_and_custom_sheets.dart:4` | `flutter/lib/application/custom_schedule.dart` |
| `flutter/lib/features/schedule/schedule_export_and_custom_sheets.dart:5` | `flutter/lib/application/schedule_ics.dart` |
| `flutter/lib/features/schedule/schedule_export_and_custom_sheets.dart:6` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/schedule/schedule_export_and_custom_sheets.dart:7` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/schedule/schedule_export_and_custom_sheets.dart:8` | `flutter/lib/widgets/ginkgo_modal_sheet.dart` |
| `flutter/lib/features/schedule/schedule_grid.dart:6` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/schedule/schedule_grid.dart:7` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/schedule/schedule_grid.dart:8` | `flutter/lib/widgets/day_scroll_physics.dart` |
| `flutter/lib/features/schedule/schedule_grid_course_block.dart:3` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/schedule/schedule_grid_course_block.dart:4` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/schedule/schedule_grid_layout.dart:3` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/schedule/schedule_page.dart:6` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/schedule/schedule_page.dart:7` | `flutter/lib/application/custom_schedule.dart` |
| `flutter/lib/features/schedule/schedule_page.dart:8` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/features/schedule/schedule_page.dart:9` | `flutter/lib/application/platform_actions.dart` |
| `flutter/lib/features/schedule/schedule_page.dart:10` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/schedule/schedule_page.dart:11` | `flutter/lib/shared/school_timestamp.dart` |
| `flutter/lib/features/schedule/schedule_page.dart:12` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/schedule/schedule_page.dart:13` | `flutter/lib/widgets/desktop_content_frame.dart` |
| `flutter/lib/features/schedule/schedule_page.dart:14` | `flutter/lib/widgets/long_page_scroll.dart` |
| `flutter/lib/features/schedule/schedule_style.dart:3` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/schedule/schedule_style.dart:4` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/schedule/schedule_style.dart:5` | `flutter/lib/shared/school_timestamp.dart` |
| `flutter/lib/features/schedule/schedule_style.dart:6` | `flutter/lib/shared/today_time.dart` |
| `flutter/lib/features/schedule/schedule_views.dart:4` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/schedule/schedule_views.dart:5` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/schedule/schedule_views.dart:6` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/schedule/schedule_views.dart:7` | `flutter/lib/widgets/ginkgo_visuals.dart` |
| `flutter/lib/features/schedule/schedule_week_strip.dart:3` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/schedule/schedule_week_strip.dart:4` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/schedule/schedule_widgets.dart:3` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/schedule/schedule_widgets.dart:4` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/schedule/schedule_widgets.dart:5` | `flutter/lib/widgets/academic_widgets.dart` |
| `flutter/lib/features/schedule/schedule_widgets.dart:6` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/schedule/schedule_widgets.dart:7` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/settings/accent_theme_preview.dart:3` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/settings/accent_theme_preview.dart:4` | `flutter/lib/shared/app_preferences.dart` |
| `flutter/lib/features/settings/gateway_challenge_page.dart:5` | `flutter/lib/application/auth_challenge.dart` |
| `flutter/lib/features/settings/gateway_challenge_page.dart:2` | `flutter/lib/application/gateway_verification_failure.dart` |
| `flutter/lib/features/settings/gateway_challenge_page.dart:6` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/settings/gateway_challenge_page.dart:7` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/settings/gateway_challenge_page.dart:8` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/settings/gateway_challenge_page.dart:1` | `flutter/lib/widgets/maintenance_scaffold.dart` |
| `flutter/lib/features/settings/maintenance_pages.dart:10` | `flutter/lib/application/library_stats.dart` |
| `flutter/lib/features/settings/maintenance_pages.dart:9` | `flutter/lib/application/maintenance.dart` |
| `flutter/lib/features/settings/maintenance_pages.dart:4` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/settings/maintenance_pages.dart:11` | `flutter/lib/platform/update_controller.dart` |
| `flutter/lib/features/settings/maintenance_pages.dart:12` | `flutter/lib/platform/update_download_section.dart` |
| `flutter/lib/features/settings/maintenance_pages.dart:5` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/settings/maintenance_pages.dart:6` | `flutter/lib/widgets/ginkgo_mark.dart` |
| `flutter/lib/features/settings/maintenance_pages.dart:7` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/settings/maintenance_pages.dart:1` | `flutter/lib/widgets/maintenance_scaffold.dart` |
| `flutter/lib/features/settings/maintenance_pages.dart:8` | `flutter/lib/widgets/release_notes_view.dart` |
| `flutter/lib/features/settings/network_diagnostics_live_section.dart:3` | `flutter/lib/application/service_health.dart` |
| `flutter/lib/features/settings/network_diagnostics_live_section.dart:4` | `flutter/lib/application/session_reauth.dart` |
| `flutter/lib/features/settings/network_diagnostics_live_section.dart:5` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/settings/network_diagnostics_live_section.dart:6` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/settings/network_diagnostics_live_section.dart:7` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/settings/network_diagnostics_page.dart:6` | `flutter/lib/application/bykc.dart` |
| `flutter/lib/features/settings/network_diagnostics_page.dart:8` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/settings/network_diagnostics_page.dart:9` | `flutter/lib/application/graduate.dart` |
| `flutter/lib/features/settings/network_diagnostics_page.dart:7` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/features/settings/network_diagnostics_page.dart:10` | `flutter/lib/application/service_health.dart` |
| `flutter/lib/features/settings/network_diagnostics_page.dart:4` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/settings/network_diagnostics_page.dart:5` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/settings/network_diagnostics_page.dart:1` | `flutter/lib/widgets/maintenance_scaffold.dart` |
| `flutter/lib/features/settings/preferences_pages.dart:8` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/settings/preferences_pages.dart:12` | `flutter/lib/platform/system_settings_service.dart` |
| `flutter/lib/features/settings/preferences_pages.dart:6` | `flutter/lib/shared/app_preferences.dart` |
| `flutter/lib/features/settings/preferences_pages.dart:13` | `flutter/lib/shared/reminders.dart` |
| `flutter/lib/features/settings/preferences_pages.dart:9` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/settings/preferences_pages.dart:10` | `flutter/lib/widgets/ginkgo_mark.dart` |
| `flutter/lib/features/settings/preferences_pages.dart:11` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/settings/preferences_pages.dart:1` | `flutter/lib/widgets/maintenance_scaffold.dart` |
| `flutter/lib/features/settings/settings_page.dart:23` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/settings/settings_page.dart:13` | `flutter/lib/application/maintenance.dart` |
| `flutter/lib/features/settings/settings_page.dart:12` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/features/settings/settings_page.dart:17` | `flutter/lib/application/query_snapshots.dart` |
| `flutter/lib/features/settings/settings_page.dart:18` | `flutter/lib/application/service_capabilities.dart` |
| `flutter/lib/features/settings/settings_page.dart:19` | `flutter/lib/application/service_health.dart` |
| `flutter/lib/features/settings/settings_page.dart:20` | `flutter/lib/application/session_reauth.dart` |
| `flutter/lib/features/settings/settings_page.dart:7` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/settings/settings_page.dart:21` | `flutter/lib/features/learning/learning_snapshots_page.dart` |
| `flutter/lib/features/settings/settings_page.dart:10` | `flutter/lib/shared/app_preferences.dart` |
| `flutter/lib/features/settings/settings_page.dart:16` | `flutter/lib/shared/query_cache_scope.dart` |
| `flutter/lib/features/settings/settings_page.dart:8` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/settings/settings_page.dart:9` | `flutter/lib/widgets/ginkgo_visuals.dart` |
| `flutter/lib/features/settings/settings_page.dart:11` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/settings/settings_route_section.dart:3` | `flutter/lib/application/auth_challenge.dart` |
| `flutter/lib/features/settings/settings_route_section.dart:4` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/settings/settings_route_section.dart:5` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/features/settings/settings_route_section.dart:7` | `flutter/lib/application/session_reauth.dart` |
| `flutter/lib/features/settings/settings_route_section.dart:8` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/settings/settings_route_section.dart:9` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/settings/settings_route_section.dart:10` | `flutter/lib/widgets/verified_route_label.dart` |
| `flutter/lib/features/settings/startup_update_hint.dart:3` | `flutter/lib/application/diagnostic_log.dart` |
| `flutter/lib/features/settings/startup_update_hint.dart:4` | `flutter/lib/application/startup_update_controller.dart` |
| `flutter/lib/features/settings/startup_update_hint.dart:5` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/shuttle/shuttle_page.dart:13` | `flutter/lib/application/shuttle.dart` |
| `flutter/lib/features/shuttle/shuttle_page.dart:5` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/shuttle/shuttle_page.dart:8` | `flutter/lib/shared/today_time.dart` |
| `flutter/lib/features/shuttle/shuttle_page.dart:9` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/shuttle/shuttle_page.dart:10` | `flutter/lib/widgets/ginkgo_visuals.dart` |
| `flutter/lib/features/shuttle/shuttle_page.dart:11` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/shuttle/shuttle_page.dart:6` | `flutter/lib/widgets/school_links.dart` |
| `flutter/lib/features/shuttle/shuttle_widgets.dart:7` | `flutter/lib/application/shuttle.dart` |
| `flutter/lib/features/shuttle/shuttle_widgets.dart:3` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/shuttle/shuttle_widgets.dart:5` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/shuttle/shuttle_widgets.dart:4` | `flutter/lib/widgets/visual_section.dart` |
| `flutter/lib/features/tasks/task_editor.dart:6` | `flutter/lib/application/local_tasks.dart` |
| `flutter/lib/features/tasks/task_editor.dart:3` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/tasks/task_editor.dart:8` | `flutter/lib/shared/school_timestamp.dart` |
| `flutter/lib/features/tasks/task_editor.dart:9` | `flutter/lib/shared/today_time.dart` |
| `flutter/lib/features/tasks/task_editor.dart:7` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/tasks/task_editor.dart:4` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/tasks/tasks_page.dart:9` | `flutter/lib/application/collection_window.dart` |
| `flutter/lib/features/tasks/tasks_page.dart:8` | `flutter/lib/application/local_tasks.dart` |
| `flutter/lib/features/tasks/tasks_page.dart:15` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/features/tasks/tasks_page.dart:11` | `flutter/lib/application/platform_actions.dart` |
| `flutter/lib/features/tasks/tasks_page.dart:12` | `flutter/lib/application/task_storage_scope.dart` |
| `flutter/lib/features/tasks/tasks_page.dart:5` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/tasks/tasks_page.dart:13` | `flutter/lib/features/homework/homework_detail_page.dart` |
| `flutter/lib/features/tasks/tasks_page.dart:18` | `flutter/lib/shared/reminders.dart` |
| `flutter/lib/features/tasks/tasks_page.dart:20` | `flutter/lib/shared/school_clock_state.dart` |
| `flutter/lib/features/tasks/tasks_page.dart:19` | `flutter/lib/shared/task_agenda.dart` |
| `flutter/lib/features/tasks/tasks_page.dart:21` | `flutter/lib/shared/today_time.dart` |
| `flutter/lib/features/tasks/tasks_page.dart:7` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/tasks/tasks_page.dart:10` | `flutter/lib/widgets/collection_toolbar.dart` |
| `flutter/lib/features/tasks/tasks_page.dart:14` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/tasks/tasks_widgets.dart:6` | `flutter/lib/application/local_tasks.dart` |
| `flutter/lib/features/tasks/tasks_widgets.dart:7` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/tasks/tasks_widgets.dart:8` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/today/today_action_row.dart:3` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/today/today_action_row.dart:4` | `flutter/lib/widgets/press_feedback.dart` |
| `flutter/lib/features/today/today_checkin_section.dart:3` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/today/today_checkin_section.dart:4` | `flutter/lib/application/refresh_section.dart` |
| `flutter/lib/features/today/today_checkin_section.dart:5` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/today/today_checkin_section.dart:6` | `flutter/lib/shared/checkin_visibility.dart` |
| `flutter/lib/features/today/today_checkin_section.dart:7` | `flutter/lib/shared/course_visibility.dart` |
| `flutter/lib/features/today/today_checkin_section.dart:10` | `flutter/lib/shared/today_time.dart` |
| `flutter/lib/features/today/today_checkin_section.dart:8` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/today/today_checkin_section.dart:9` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/today/today_course_focus.dart:3` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/today/today_course_focus.dart:4` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/today/today_course_focus.dart:5` | `flutter/lib/shared/checkin_visibility.dart` |
| `flutter/lib/features/today/today_course_focus.dart:6` | `flutter/lib/shared/today_time.dart` |
| `flutter/lib/features/today/today_course_focus.dart:7` | `flutter/lib/widgets/press_feedback.dart` |
| `flutter/lib/features/today/today_course_list.dart:4` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/today/today_course_list.dart:3` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/today/today_course_section.dart:3` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/today/today_course_section.dart:4` | `flutter/lib/application/refresh_section.dart` |
| `flutter/lib/features/today/today_course_section.dart:5` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/today/today_course_section.dart:6` | `flutter/lib/shared/school_timestamp.dart` |
| `flutter/lib/features/today/today_course_section.dart:7` | `flutter/lib/shared/today_time.dart` |
| `flutter/lib/features/today/today_course_section.dart:8` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/today/today_course_section.dart:9` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/today/today_desktop_board.dart:5` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/today/today_desktop_board.dart:6` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/today/today_desktop_board.dart:7` | `flutter/lib/widgets/desktop_content_frame.dart` |
| `flutter/lib/features/today/today_desktop_board.dart:8` | `flutter/lib/widgets/desktop_feedback.dart` |
| `flutter/lib/features/today/today_desktop_board.dart:9` | `flutter/lib/widgets/ginkgo_visuals.dart` |
| `flutter/lib/features/today/today_desktop_course.dart:5` | `flutter/lib/design/tokens.dart` |
| `flutter/lib/features/today/today_desktop_course.dart:6` | `flutter/lib/widgets/desktop_feedback.dart` |
| `flutter/lib/features/today/today_exam_section.dart:2` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/today/today_exam_section.dart:4` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/features/today/today_exam_section.dart:3` | `flutter/lib/application/refresh_section.dart` |
| `flutter/lib/features/today/today_exam_section.dart:5` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/today/today_exam_section.dart:7` | `flutter/lib/shared/school_timestamp.dart` |
| `flutter/lib/features/today/today_exam_section.dart:6` | `flutter/lib/shared/today_time.dart` |
| `flutter/lib/features/today/today_exam_section.dart:8` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/today/today_exam_section.dart:9` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/today/today_grade_notice_banner.dart:5` | `flutter/lib/application/grade_baseline.dart` |
| `flutter/lib/features/today/today_grade_notice_banner.dart:6` | `flutter/lib/application/local_feature_store.dart` |
| `flutter/lib/features/today/today_grade_notice_banner.dart:7` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/today/today_grade_notice_banner.dart:8` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/today/today_homework_section.dart:3` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/today/today_homework_section.dart:4` | `flutter/lib/application/refresh_section.dart` |
| `flutter/lib/features/today/today_homework_section.dart:5` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/today/today_homework_section.dart:7` | `flutter/lib/shared/course_visibility.dart` |
| `flutter/lib/features/today/today_homework_section.dart:6` | `flutter/lib/shared/homework_projection.dart` |
| `flutter/lib/features/today/today_homework_section.dart:8` | `flutter/lib/shared/school_timestamp.dart` |
| `flutter/lib/features/today/today_homework_section.dart:9` | `flutter/lib/shared/today_time.dart` |
| `flutter/lib/features/today/today_homework_section.dart:10` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/today/today_homework_section.dart:11` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/today/today_notices_section.dart:2` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/features/today/today_notices_section.dart:3` | `flutter/lib/application/notice_feed.dart` |
| `flutter/lib/features/today/today_notices_section.dart:4` | `flutter/lib/application/notices.dart` |
| `flutter/lib/features/today/today_notices_section.dart:5` | `flutter/lib/shared/today_time.dart` |
| `flutter/lib/features/today/today_notices_section.dart:6` | `flutter/lib/widgets/school_links.dart` |
| `flutter/lib/features/today/today_page.dart:5` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/today/today_page.dart:6` | `flutter/lib/application/local_tasks.dart` |
| `flutter/lib/features/today/today_page.dart:14` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/features/today/today_page.dart:15` | `flutter/lib/application/platform_actions.dart` |
| `flutter/lib/features/today/today_page.dart:8` | `flutter/lib/application/refresh_section.dart` |
| `flutter/lib/features/today/today_page.dart:9` | `flutter/lib/application/service_capabilities.dart` |
| `flutter/lib/features/today/today_page.dart:7` | `flutter/lib/application/task_storage_scope.dart` |
| `flutter/lib/features/today/today_page.dart:10` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/today/today_page.dart:12` | `flutter/lib/features/settings/network_diagnostics_page.dart` |
| `flutter/lib/features/today/today_page.dart:13` | `flutter/lib/shared/course_visibility.dart` |
| `flutter/lib/features/today/today_page.dart:16` | `flutter/lib/shared/homework_feed.dart` |
| `flutter/lib/features/today/today_page.dart:17` | `flutter/lib/shared/homework_projection.dart` |
| `flutter/lib/features/today/today_page.dart:18` | `flutter/lib/shared/query_cache_scope.dart` |
| `flutter/lib/features/today/today_page.dart:19` | `flutter/lib/shared/school_clock_state.dart` |
| `flutter/lib/features/today/today_page.dart:20` | `flutter/lib/shared/school_timestamp.dart` |
| `flutter/lib/features/today/today_page.dart:21` | `flutter/lib/shared/today_time.dart` |
| `flutter/lib/features/today/today_page.dart:22` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/today/today_page.dart:23` | `flutter/lib/widgets/desktop_content_frame.dart` |
| `flutter/lib/features/today/today_page.dart:24` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/today/today_page.dart:11` | `flutter/lib/widgets/top_bounce_scroll_physics.dart` |
| `flutter/lib/features/today/today_page_actions.dart:3` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/today/today_page_actions.dart:6` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/features/today/today_page_actions.dart:7` | `flutter/lib/application/platform_actions.dart` |
| `flutter/lib/features/today/today_page_actions.dart:4` | `flutter/lib/features/homework/homework_detail_page.dart` |
| `flutter/lib/features/today/today_page_actions.dart:5` | `flutter/lib/features/tasks/tasks_page.dart` |
| `flutter/lib/features/today/today_page_actions.dart:8` | `flutter/lib/shared/course_visibility.dart` |
| `flutter/lib/features/today/today_page_actions.dart:9` | `flutter/lib/shared/today_time.dart` |
| `flutter/lib/features/today/today_page_header.dart:3` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/today/today_page_header.dart:4` | `flutter/lib/shared/school_timestamp.dart` |
| `flutter/lib/features/today/today_page_header.dart:5` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/today/today_page_header.dart:6` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/today/today_presentation.dart:2` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/today/today_presentation.dart:3` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/today/today_presentation.dart:4` | `flutter/lib/widgets/ginkgo_visuals.dart` |
| `flutter/lib/features/today/today_presentation.dart:6` | `flutter/lib/widgets/visual_section.dart` |
| `flutter/lib/features/today/today_status_strip.dart:3` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/today/today_status_strip.dart:4` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/features/today/today_status_strip.dart:5` | `flutter/lib/application/service_health.dart` |
| `flutter/lib/features/today/today_status_strip.dart:6` | `flutter/lib/application/session_reauth.dart` |
| `flutter/lib/features/today/today_status_strip.dart:7` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/today/today_status_strip.dart:8` | `flutter/lib/shared/app_preferences.dart` |
| `flutter/lib/features/today/today_status_strip.dart:9` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/today/today_status_strip.dart:10` | `flutter/lib/widgets/verified_route_label.dart` |
| `flutter/lib/features/today/today_tasks_section.dart:3` | `flutter/lib/application/local_tasks.dart` |
| `flutter/lib/features/today/today_tasks_section.dart:4` | `flutter/lib/application/refresh_section.dart` |
| `flutter/lib/features/today/today_tasks_section.dart:5` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/today/today_tasks_section.dart:6` | `flutter/lib/shared/homework_projection.dart` |
| `flutter/lib/features/today/today_tasks_section.dart:7` | `flutter/lib/shared/task_agenda.dart` |
| `flutter/lib/features/today/today_tasks_section.dart:8` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/today/today_tasks_section.dart:9` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/undergraduate/undergraduate_page.dart:3` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/undergraduate/undergraduate_page.dart:4` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/features/undergraduate/undergraduate_page.dart:5` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/undergraduate/undergraduate_page.dart:6` | `flutter/lib/shared/school_timestamp.dart` |
| `flutter/lib/features/undergraduate/undergraduate_page.dart:7` | `flutter/lib/widgets/academic_widgets.dart` |
| `flutter/lib/features/undergraduate/undergraduate_page.dart:8` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/undergraduate/undergraduate_page.dart:9` | `flutter/lib/widgets/desktop_content_frame.dart` |
| `flutter/lib/features/undergraduate/undergraduate_page.dart:10` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/features/undergraduate/undergraduate_sections.dart:3` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/features/undergraduate/undergraduate_sections.dart:4` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/features/undergraduate/undergraduate_sections.dart:5` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/features/undergraduate/undergraduate_sections.dart:6` | `flutter/lib/widgets/feature_intro.dart` |
| `flutter/lib/features/undergraduate/undergraduate_sections.dart:7` | `flutter/lib/widgets/ginkgo_visuals.dart` |
| `flutter/lib/infrastructure/background_reminders.dart:3` | `flutter/lib/application/background_reminders.dart` |
| `flutter/lib/infrastructure/background_reminders.dart:4` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/infrastructure/background_reminders.dart:5` | `flutter/lib/shared/app_preferences.dart` |
| `flutter/lib/infrastructure/background_reminders.dart:6` | `flutter/lib/shared/homework_visibility.dart` |
| `flutter/lib/infrastructure/background_reminders.dart:11` | `flutter/lib/src/rust/api/live.dart` |
| `flutter/lib/infrastructure/bykc_decode.dart:1` | `flutter/lib/application/bykc.dart` |
| `flutter/lib/infrastructure/bykc_decode.dart:2` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/infrastructure/bykc_decode.dart:3` | `flutter/lib/src/rust/api/live/bykc.dart` |
| `flutter/lib/infrastructure/cgyy_decode.dart:1` | `flutter/lib/application/cgyy_models.dart` |
| `flutter/lib/infrastructure/cgyy_decode.dart:2` | `flutter/lib/src/rust/api/live/cgyy.dart` |
| `flutter/lib/infrastructure/checkin_qr_saver.dart:6` | `flutter/lib/application/checkin_qr.dart` |
| `flutter/lib/infrastructure/checkin_qr_saver.dart:7` | `flutter/lib/application/file_actions.dart` |
| `flutter/lib/infrastructure/checkin_qr_saver.dart:8` | `flutter/lib/application/homework_files.dart` |
| `flutter/lib/infrastructure/course_visibility_file_store.dart:8` | `flutter/lib/shared/course_visibility.dart` |
| `flutter/lib/infrastructure/daily_snapshot_read.dart:1` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/infrastructure/daily_snapshot_read.dart:2` | `flutter/lib/application/session_memory_cache.dart` |
| `flutter/lib/infrastructure/demo_bhpan.dart:3` | `flutter/lib/application/bhpan.dart` |
| `flutter/lib/infrastructure/demo_bhpan.dart:4` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/infrastructure/demo_bhpan_seed.dart:4` | `flutter/lib/application/bhpan.dart` |
| `flutter/lib/infrastructure/demo_cloud_print.dart:4` | `flutter/lib/application/cloud_print.dart` |
| `flutter/lib/infrastructure/demo_cloud_print.dart:5` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/infrastructure/demo_evaluation.dart:1` | `flutter/lib/application/evaluation.dart` |
| `flutter/lib/infrastructure/demo_finance.dart:1` | `flutter/lib/application/finance.dart` |
| `flutter/lib/infrastructure/demo_graduate_credit_map.dart:1` | `flutter/lib/application/graduate_credit_map.dart` |
| `flutter/lib/infrastructure/demo_homework_files.dart:4` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/infrastructure/demo_homework_files.dart:3` | `flutter/lib/application/homework_files.dart` |
| `flutter/lib/infrastructure/demo_learning.dart:4` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/infrastructure/demo_learning.dart:5` | `flutter/lib/application/learning.dart` |
| `flutter/lib/infrastructure/demo_learning.dart:6` | `flutter/lib/application/learning_context.dart` |
| `flutter/lib/infrastructure/demo_library_loans.dart:1` | `flutter/lib/application/library_loans.dart` |
| `flutter/lib/infrastructure/demo_mirror_service.dart:30` | `flutter/lib/application/bykc.dart` |
| `flutter/lib/infrastructure/demo_mirror_service.dart:6` | `flutter/lib/application/campus_activities.dart` |
| `flutter/lib/infrastructure/demo_mirror_service.dart:2` | `flutter/lib/application/career.dart` |
| `flutter/lib/infrastructure/demo_mirror_service.dart:29` | `flutter/lib/application/cgyy_models.dart` |
| `flutter/lib/infrastructure/demo_mirror_service.dart:3` | `flutter/lib/application/checkin_progress.dart` |
| `flutter/lib/infrastructure/demo_mirror_service.dart:1` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/infrastructure/demo_mirror_service.dart:8` | `flutter/lib/application/exercise.dart` |
| `flutter/lib/infrastructure/demo_mirror_service.dart:31` | `flutter/lib/application/graduate.dart` |
| `flutter/lib/infrastructure/demo_mirror_service.dart:10` | `flutter/lib/application/homework_files.dart` |
| `flutter/lib/infrastructure/demo_mirror_service.dart:32` | `flutter/lib/application/library_books.dart` |
| `flutter/lib/infrastructure/demo_mirror_service.dart:4` | `flutter/lib/application/library_holdings.dart` |
| `flutter/lib/infrastructure/demo_mirror_service.dart:33` | `flutter/lib/application/library_stats.dart` |
| `flutter/lib/infrastructure/demo_mirror_service.dart:5` | `flutter/lib/application/local_tasks_read.dart` |
| `flutter/lib/infrastructure/demo_mirror_service.dart:37` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/infrastructure/demo_mirror_service.dart:7` | `flutter/lib/application/notices.dart` |
| `flutter/lib/infrastructure/demo_mirror_service.dart:9` | `flutter/lib/application/shuttle.dart` |
| `flutter/lib/infrastructure/demo_mirror_service.dart:38` | `flutter/lib/src/rust/api/live.dart` |
| `flutter/lib/infrastructure/demo_mirror_service.dart:39` | `flutter/lib/src/rust/api/live/bykc.dart` |
| `flutter/lib/infrastructure/demo_mirror_service.dart:40` | `flutter/lib/src/rust/api/live/campus_info.dart` |
| `flutter/lib/infrastructure/demo_mirror_service.dart:41` | `flutter/lib/src/rust/api/live/cgyy.dart` |
| `flutter/lib/infrastructure/demo_mirror_service.dart:42` | `flutter/lib/src/rust/api/live/graduate.dart` |
| `flutter/lib/infrastructure/demo_mirror_service.dart:43` | `flutter/lib/src/rust/api/live/homework.dart` |
| `flutter/lib/infrastructure/demo_mirror_service.dart:44` | `flutter/lib/src/rust/api/live/library.dart` |
| `flutter/lib/infrastructure/demo_mirror_service.dart:45` | `flutter/lib/src/rust/api/live/tasks.dart` |
| `flutter/lib/infrastructure/demo_mirror_service.dart:46` | `flutter/lib/src/rust/api/mirror.dart` |
| `flutter/lib/infrastructure/demo_network_account.dart:1` | `flutter/lib/application/network_account.dart` |
| `flutter/lib/infrastructure/file_delete_journal.dart:5` | `flutter/lib/application/delete_journal.dart` |
| `flutter/lib/infrastructure/graduate_credit_map_payload.dart:1` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/infrastructure/graduate_credit_map_payload.dart:2` | `flutter/lib/application/graduate_credit_map.dart` |
| `flutter/lib/infrastructure/graduate_credit_map_payload.dart:3` | `flutter/lib/src/rust/api/live/graduate.dart` |
| `flutter/lib/infrastructure/graduate_decode.dart:1` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/infrastructure/graduate_decode.dart:2` | `flutter/lib/application/graduate.dart` |
| `flutter/lib/infrastructure/graduate_decode.dart:3` | `flutter/lib/src/rust/api/live/graduate.dart` |
| `flutter/lib/infrastructure/homework_file_io.dart:6` | `flutter/lib/application/bhpan.dart` |
| `flutter/lib/infrastructure/homework_file_io.dart:7` | `flutter/lib/application/file_actions.dart` |
| `flutter/lib/infrastructure/homework_file_io.dart:8` | `flutter/lib/application/homework_files.dart` |
| `flutter/lib/infrastructure/learning_file_actions.dart:1` | `flutter/lib/application/file_actions.dart` |
| `flutter/lib/infrastructure/learning_file_actions.dart:2` | `flutter/lib/application/homework_files.dart` |
| `flutter/lib/infrastructure/learning_file_actions.dart:3` | `flutter/lib/application/learning_file_actions.dart` |
| `flutter/lib/infrastructure/learning_file_actions.dart:4` | `flutter/lib/application/learning_models.dart` |
| `flutter/lib/infrastructure/learning_snapshot_store.dart:7` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/infrastructure/learning_snapshot_store.dart:8` | `flutter/lib/application/query_snapshots.dart` |
| `flutter/lib/infrastructure/learning_snapshot_store.dart:9` | `flutter/lib/application/serial_queue.dart` |
| `flutter/lib/infrastructure/learning_snapshot_store.dart:10` | `flutter/lib/src/rust/api/live/snapshots.dart` |
| `flutter/lib/infrastructure/library_books_decode.dart:1` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/infrastructure/library_books_decode.dart:2` | `flutter/lib/application/library_books.dart` |
| `flutter/lib/infrastructure/library_books_decode.dart:3` | `flutter/lib/src/rust/api/live/public_catalog.dart` |
| `flutter/lib/infrastructure/library_holdings_decode.dart:1` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/infrastructure/library_holdings_decode.dart:2` | `flutter/lib/application/library_holdings.dart` |
| `flutter/lib/infrastructure/library_holdings_decode.dart:3` | `flutter/lib/src/rust/api/live/public_catalog.dart` |
| `flutter/lib/infrastructure/library_stats_decode.dart:1` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/infrastructure/library_stats_decode.dart:2` | `flutter/lib/application/library_stats.dart` |
| `flutter/lib/infrastructure/library_stats_decode.dart:3` | `flutter/lib/src/rust/api/live/library.dart` |
| `flutter/lib/infrastructure/local_feature_file_store.dart:8` | `flutter/lib/application/grade_baseline.dart` |
| `flutter/lib/infrastructure/local_feature_file_store.dart:9` | `flutter/lib/application/local_feature_store.dart` |
| `flutter/lib/infrastructure/local_feature_file_store.dart:10` | `flutter/lib/application/serial_queue.dart` |
| `flutter/lib/infrastructure/local_tasks_decode.dart:1` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/infrastructure/local_tasks_decode.dart:2` | `flutter/lib/application/local_tasks.dart` |
| `flutter/lib/infrastructure/local_tasks_decode.dart:3` | `flutter/lib/src/rust/api/live/tasks.dart` |
| `flutter/lib/infrastructure/maintenance_service.dart:10` | `flutter/lib/application/library_stats.dart` |
| `flutter/lib/infrastructure/maintenance_service.dart:12` | `flutter/lib/application/maintenance.dart` |
| `flutter/lib/infrastructure/maintenance_service.dart:14` | `flutter/lib/src/rust/api/live.dart` |
| `flutter/lib/infrastructure/maintenance_service.dart:15` | `flutter/lib/src/rust/api/live/updates.dart` |
| `flutter/lib/infrastructure/maintenance_service.dart:16` | `flutter/lib/src/rust/api/mirror.dart` |
| `flutter/lib/infrastructure/mirror_runtime.dart:1` | `flutter/lib/src/rust/frb_generated.dart` |
| `flutter/lib/infrastructure/native_academic.dart:3` | `flutter/lib/application/checkin_progress.dart` |
| `flutter/lib/infrastructure/native_academic.dart:4` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/infrastructure/native_academic.dart:5` | `flutter/lib/application/service_health.dart` |
| `flutter/lib/infrastructure/native_academic.dart:6` | `flutter/lib/src/rust/api/live/academic.dart` |
| `flutter/lib/infrastructure/native_academic.dart:7` | `flutter/lib/src/rust/api/live/checkin.dart` |
| `flutter/lib/infrastructure/native_academic.dart:8` | `flutter/lib/src/rust/api/mirror.dart` |
| `flutter/lib/infrastructure/native_auth_challenge.dart:5` | `flutter/lib/application/auth_challenge.dart` |
| `flutter/lib/infrastructure/native_auth_challenge.dart:1` | `flutter/lib/application/gateway_verification_failure.dart` |
| `flutter/lib/infrastructure/native_auth_challenge.dart:6` | `flutter/lib/src/rust/api/live/auth_challenge.dart` |
| `flutter/lib/infrastructure/native_bhpan.dart:3` | `flutter/lib/application/bhpan.dart` |
| `flutter/lib/infrastructure/native_bhpan.dart:4` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/infrastructure/native_bhpan.dart:6` | `flutter/lib/application/service_health.dart` |
| `flutter/lib/infrastructure/native_bhpan.dart:5` | `flutter/lib/application/upload_file.dart` |
| `flutter/lib/infrastructure/native_bhpan.dart:10` | `flutter/lib/src/rust/api/live/bhpan.dart` |
| `flutter/lib/infrastructure/native_bhpan.dart:9` | `flutter/lib/src/rust/api/live/upload_buffer.dart` |
| `flutter/lib/infrastructure/native_campus_activities.dart:1` | `flutter/lib/application/campus_activities.dart` |
| `flutter/lib/infrastructure/native_campus_activities.dart:2` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/infrastructure/native_campus_activities.dart:3` | `flutter/lib/application/service_health.dart` |
| `flutter/lib/infrastructure/native_campus_activities.dart:4` | `flutter/lib/src/rust/api/live/campus_info.dart` |
| `flutter/lib/infrastructure/native_campus_info.dart:1` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/infrastructure/native_campus_info.dart:2` | `flutter/lib/application/local_tasks_read.dart` |
| `flutter/lib/infrastructure/native_campus_info.dart:3` | `flutter/lib/application/notices.dart` |
| `flutter/lib/infrastructure/native_campus_info.dart:4` | `flutter/lib/application/service_health.dart` |
| `flutter/lib/infrastructure/native_campus_info.dart:5` | `flutter/lib/application/shuttle.dart` |
| `flutter/lib/infrastructure/native_campus_info.dart:6` | `flutter/lib/src/rust/api/live.dart` |
| `flutter/lib/infrastructure/native_campus_info.dart:7` | `flutter/lib/src/rust/api/live/campus_info.dart` |
| `flutter/lib/infrastructure/native_campus_info.dart:8` | `flutter/lib/src/rust/api/live/classroom.dart` |
| `flutter/lib/infrastructure/native_campus_info.dart:9` | `flutter/lib/src/rust/api/live/public_catalog.dart` |
| `flutter/lib/infrastructure/native_campus_info.dart:10` | `flutter/lib/src/rust/api/live/tasks.dart` |
| `flutter/lib/infrastructure/native_career.dart:1` | `flutter/lib/application/career.dart` |
| `flutter/lib/infrastructure/native_career.dart:3` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/infrastructure/native_career.dart:2` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/infrastructure/native_career.dart:4` | `flutter/lib/application/service_health.dart` |
| `flutter/lib/infrastructure/native_career.dart:5` | `flutter/lib/src/rust/api/live/campus_info.dart` |
| `flutter/lib/infrastructure/native_cgyy_bykc.dart:5` | `flutter/lib/application/bykc.dart` |
| `flutter/lib/infrastructure/native_cgyy_bykc.dart:6` | `flutter/lib/application/cgyy_commands.dart` |
| `flutter/lib/infrastructure/native_cgyy_bykc.dart:7` | `flutter/lib/application/cgyy_models.dart` |
| `flutter/lib/infrastructure/native_cgyy_bykc.dart:8` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/infrastructure/native_cgyy_bykc.dart:9` | `flutter/lib/application/service_health.dart` |
| `flutter/lib/infrastructure/native_cgyy_bykc.dart:10` | `flutter/lib/src/rust/api/live/bykc.dart` |
| `flutter/lib/infrastructure/native_cgyy_bykc.dart:11` | `flutter/lib/src/rust/api/live/cgyy.dart` |
| `flutter/lib/infrastructure/native_cloud_print.dart:3` | `flutter/lib/application/cloud_print.dart` |
| `flutter/lib/infrastructure/native_cloud_print.dart:4` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/infrastructure/native_cloud_print.dart:6` | `flutter/lib/application/service_health.dart` |
| `flutter/lib/infrastructure/native_cloud_print.dart:5` | `flutter/lib/application/upload_file.dart` |
| `flutter/lib/infrastructure/native_cloud_print.dart:10` | `flutter/lib/src/rust/api/live/cloud_print.dart` |
| `flutter/lib/infrastructure/native_cloud_print.dart:9` | `flutter/lib/src/rust/api/live/upload_buffer.dart` |
| `flutter/lib/infrastructure/native_evaluation.dart:1` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/infrastructure/native_evaluation.dart:2` | `flutter/lib/application/evaluation.dart` |
| `flutter/lib/infrastructure/native_evaluation.dart:3` | `flutter/lib/application/service_health.dart` |
| `flutter/lib/infrastructure/native_evaluation.dart:5` | `flutter/lib/src/rust/api/live/evaluation.dart` |
| `flutter/lib/infrastructure/native_exercise.dart:1` | `flutter/lib/application/exercise.dart` |
| `flutter/lib/infrastructure/native_exercise.dart:2` | `flutter/lib/application/failure_code.dart` |
| `flutter/lib/infrastructure/native_exercise.dart:4` | `flutter/lib/src/rust/api/live/exercise.dart` |
| `flutter/lib/infrastructure/native_finance.dart:1` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/infrastructure/native_finance.dart:2` | `flutter/lib/application/finance.dart` |
| `flutter/lib/infrastructure/native_finance.dart:3` | `flutter/lib/application/service_health.dart` |
| `flutter/lib/infrastructure/native_finance.dart:5` | `flutter/lib/src/rust/api/live/finance.dart` |
| `flutter/lib/infrastructure/native_graduate.dart:1` | `flutter/lib/application/graduate.dart` |
| `flutter/lib/infrastructure/native_graduate.dart:2` | `flutter/lib/application/graduate_credit_map.dart` |
| `flutter/lib/infrastructure/native_graduate.dart:3` | `flutter/lib/application/service_health.dart` |
| `flutter/lib/infrastructure/native_graduate.dart:4` | `flutter/lib/src/rust/api/live/graduate.dart` |
| `flutter/lib/infrastructure/native_homework_files.dart:6` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/infrastructure/native_homework_files.dart:8` | `flutter/lib/application/homework_files.dart` |
| `flutter/lib/infrastructure/native_homework_files.dart:9` | `flutter/lib/application/service_health.dart` |
| `flutter/lib/infrastructure/native_homework_files.dart:7` | `flutter/lib/application/upload_file.dart` |
| `flutter/lib/infrastructure/native_homework_files.dart:15` | `flutter/lib/src/rust/api/live/homework.dart` |
| `flutter/lib/infrastructure/native_homework_files.dart:13` | `flutter/lib/src/rust/api/live/upload_buffer.dart` |
| `flutter/lib/infrastructure/native_learning.dart:5` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/infrastructure/native_learning.dart:6` | `flutter/lib/application/learning.dart` |
| `flutter/lib/infrastructure/native_learning.dart:7` | `flutter/lib/application/learning_context.dart` |
| `flutter/lib/infrastructure/native_learning.dart:8` | `flutter/lib/src/rust/api/live/homework.dart` |
| `flutter/lib/infrastructure/native_learning.dart:9` | `flutter/lib/src/rust/api/live/learning.dart` |
| `flutter/lib/infrastructure/native_library.dart:1` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/infrastructure/native_library.dart:2` | `flutter/lib/application/library_books.dart` |
| `flutter/lib/infrastructure/native_library.dart:3` | `flutter/lib/application/library_holdings.dart` |
| `flutter/lib/infrastructure/native_library.dart:4` | `flutter/lib/application/library_stats.dart` |
| `flutter/lib/infrastructure/native_library.dart:5` | `flutter/lib/application/service_health.dart` |
| `flutter/lib/infrastructure/native_library.dart:6` | `flutter/lib/src/rust/api/live.dart` |
| `flutter/lib/infrastructure/native_library.dart:7` | `flutter/lib/src/rust/api/live/library.dart` |
| `flutter/lib/infrastructure/native_library.dart:8` | `flutter/lib/src/rust/api/live/public_catalog.dart` |
| `flutter/lib/infrastructure/native_library_loans.dart:1` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/infrastructure/native_library_loans.dart:2` | `flutter/lib/application/library_loans.dart` |
| `flutter/lib/infrastructure/native_library_loans.dart:3` | `flutter/lib/application/service_health.dart` |
| `flutter/lib/infrastructure/native_library_loans.dart:4` | `flutter/lib/src/rust/api/live/library_loans.dart` |
| `flutter/lib/infrastructure/native_mirror_service.dart:3` | `flutter/lib/application/campus_activities.dart` |
| `flutter/lib/infrastructure/native_mirror_service.dart:5` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/infrastructure/native_mirror_service.dart:4` | `flutter/lib/application/delete_journal.dart` |
| `flutter/lib/infrastructure/native_mirror_service.dart:6` | `flutter/lib/application/homework_files.dart` |
| `flutter/lib/infrastructure/native_mirror_service.dart:7` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/infrastructure/native_mirror_service.dart:8` | `flutter/lib/application/saved_credential.dart` |
| `flutter/lib/infrastructure/native_mirror_service.dart:9` | `flutter/lib/application/session_memory_cache.dart` |
| `flutter/lib/infrastructure/native_mirror_service.dart:10` | `flutter/lib/src/rust/api/live.dart` |
| `flutter/lib/infrastructure/native_mirror_service.dart:11` | `flutter/lib/src/rust/api/mirror.dart` |
| `flutter/lib/infrastructure/native_network_account.dart:1` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/infrastructure/native_network_account.dart:2` | `flutter/lib/application/network_account.dart` |
| `flutter/lib/infrastructure/native_network_account.dart:3` | `flutter/lib/application/service_health.dart` |
| `flutter/lib/infrastructure/native_network_account.dart:5` | `flutter/lib/src/rust/api/live/network_account.dart` |
| `flutter/lib/infrastructure/native_platform_actions.dart:4` | `flutter/lib/application/platform_actions.dart` |
| `flutter/lib/infrastructure/native_platform_actions.dart:10` | `flutter/lib/platform/android_qr_scanner.dart` |
| `flutter/lib/infrastructure/native_platform_actions.dart:11` | `flutter/lib/platform/system_settings_service.dart` |
| `flutter/lib/infrastructure/native_reminder_planning.dart:1` | `flutter/lib/application/reminder_planning.dart` |
| `flutter/lib/infrastructure/native_reminder_planning.dart:3` | `flutter/lib/src/rust/api/reminder_planning.dart` |
| `flutter/lib/infrastructure/native_reminder_platform.dart:4` | `flutter/lib/application/reminder_platform.dart` |
| `flutter/lib/infrastructure/native_saved_credential.dart:1` | `flutter/lib/application/saved_credential.dart` |
| `flutter/lib/infrastructure/native_saved_credential.dart:3` | `flutter/lib/src/rust/api/live.dart` |
| `flutter/lib/infrastructure/native_school_rules.dart:1` | `flutter/lib/application/school_rules.dart` |
| `flutter/lib/infrastructure/native_school_rules.dart:3` | `flutter/lib/shared/today_time.dart` |
| `flutter/lib/infrastructure/native_school_rules.dart:4` | `flutter/lib/src/rust/api/rules.dart` |
| `flutter/lib/infrastructure/native_upload_buffer.dart:3` | `flutter/lib/application/upload_file.dart` |
| `flutter/lib/infrastructure/native_upload_buffer.dart:4` | `flutter/lib/src/rust/api/live/upload_buffer.dart` |
| `flutter/lib/infrastructure/notices_decode.dart:1` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/infrastructure/notices_decode.dart:2` | `flutter/lib/application/notices.dart` |
| `flutter/lib/infrastructure/notices_decode.dart:3` | `flutter/lib/src/rust/api/live/campus_info.dart` |
| `flutter/lib/infrastructure/offline_cache_store.dart:7` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/infrastructure/offline_cache_store.dart:8` | `flutter/lib/application/serial_queue.dart` |
| `flutter/lib/infrastructure/reminder_store.dart:6` | `flutter/lib/application/reminder_store.dart` |
| `flutter/lib/infrastructure/reminder_store.dart:7` | `flutter/lib/application/serial_queue.dart` |
| `flutter/lib/infrastructure/serial_reminder_platform.dart:1` | `flutter/lib/application/reminder_platform.dart` |
| `flutter/lib/infrastructure/serial_reminder_platform.dart:2` | `flutter/lib/application/serial_queue.dart` |
| `flutter/lib/infrastructure/shuttle_decode.dart:1` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/infrastructure/shuttle_decode.dart:2` | `flutter/lib/application/shuttle.dart` |
| `flutter/lib/infrastructure/shuttle_decode.dart:3` | `flutter/lib/src/rust/api/live/public_catalog.dart` |
| `flutter/lib/infrastructure/widget_sync.dart:6` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/infrastructure/widget_sync.dart:7` | `flutter/lib/application/widget_payload.dart` |
| `flutter/lib/main.dart:5` | `flutter/lib/app/ginkgo_app.dart` |
| `flutter/lib/main.dart:6` | `flutter/lib/app/ginkgo_session_shell.dart` |
| `flutter/lib/main.dart:7` | `flutter/lib/application/auth_challenge.dart` |
| `flutter/lib/main.dart:8` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/main.dart:9` | `flutter/lib/application/maintenance.dart` |
| `flutter/lib/main.dart:10` | `flutter/lib/application/school_rules.dart` |
| `flutter/lib/main.dart:25` | `flutter/lib/infrastructure/background_reminders.dart` |
| `flutter/lib/main.dart:11` | `flutter/lib/infrastructure/display_preferences_file_store.dart` |
| `flutter/lib/main.dart:12` | `flutter/lib/infrastructure/local_feature_file_store.dart` |
| `flutter/lib/main.dart:13` | `flutter/lib/infrastructure/maintenance_service.dart` |
| `flutter/lib/main.dart:14` | `flutter/lib/infrastructure/mirror_runtime.dart` |
| `flutter/lib/main.dart:15` | `flutter/lib/infrastructure/native_auth_challenge.dart` |
| `flutter/lib/main.dart:16` | `flutter/lib/infrastructure/native_platform_actions.dart` |
| `flutter/lib/main.dart:17` | `flutter/lib/infrastructure/native_school_rules.dart` |
| `flutter/lib/main.dart:18` | `flutter/lib/infrastructure/offline_cache_store.dart` |
| `flutter/lib/main.dart:21` | `flutter/lib/platform/desktop_update.dart` |
| `flutter/lib/main.dart:20` | `flutter/lib/platform/update_gate.dart` |
| `flutter/lib/main.dart:22` | `flutter/lib/shared/app_preferences.dart` |
| `flutter/lib/main.dart:29` | `flutter/lib/workspace/workspace_shell.dart` |
| `flutter/lib/mirror_service.dart:9` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/mirror_service.dart:11` | `flutter/lib/infrastructure/demo_mirror_service.dart` |
| `flutter/lib/mirror_service.dart:10` | `flutter/lib/infrastructure/native_mirror_service.dart` |
| `flutter/lib/platform/android_qr_scanner.dart:4` | `flutter/lib/application/qr_scanner.dart` |
| `flutter/lib/platform/android_qr_scanner.dart:5` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/platform/android_qr_scanner.dart:7` | `flutter/lib/shared/isbn.dart` |
| `flutter/lib/platform/android_qr_scanner.dart:8` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/platform/desktop_update.dart:7` | `flutter/lib/application/maintenance.dart` |
| `flutter/lib/platform/update_controller.dart:9` | `flutter/lib/application/maintenance.dart` |
| `flutter/lib/platform/update_controller.dart:10` | `flutter/lib/application/safe_change_notifier.dart` |
| `flutter/lib/platform/update_download_section.dart:3` | `flutter/lib/application/maintenance.dart` |
| `flutter/lib/platform/update_download_section.dart:5` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/platform/update_download_section.dart:6` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/platform/update_download_section.dart:7` | `flutter/lib/widgets/loading_widgets.dart` |
| `flutter/lib/platform/update_gate.dart:6` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/shared/app_preferences.dart:3` | `flutter/lib/application/safe_change_notifier.dart` |
| `flutter/lib/shared/app_preferences.dart:4` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/shared/checkin_sessions.dart:1` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/shared/checkin_visibility.dart:1` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/shared/course_visibility.dart:6` | `flutter/lib/application/safe_change_notifier.dart` |
| `flutter/lib/shared/homework_feed.dart:5` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/shared/homework_feed.dart:6` | `flutter/lib/application/failure_message.dart` |
| `flutter/lib/shared/homework_feed.dart:7` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/shared/homework_feed.dart:8` | `flutter/lib/application/refresh_section.dart` |
| `flutter/lib/shared/homework_projection.dart:1` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/shared/homework_projection.dart:4` | `flutter/lib/application/school_rules.dart` |
| `flutter/lib/shared/homework_projection.dart:6` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/shared/homework_visibility.dart:1` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/shared/query_cache_scope.dart:2` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/shared/reminder_controller.dart:6` | `flutter/lib/application/busy_gate.dart` |
| `flutter/lib/shared/reminder_controller.dart:7` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/shared/reminder_controller.dart:8` | `flutter/lib/application/failure_message.dart` |
| `flutter/lib/shared/reminder_controller.dart:10` | `flutter/lib/application/local_tasks.dart` |
| `flutter/lib/shared/reminder_controller.dart:9` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/shared/reminder_controller.dart:11` | `flutter/lib/application/reminder_planning.dart` |
| `flutter/lib/shared/reminder_controller.dart:14` | `flutter/lib/application/reminder_platform.dart` |
| `flutter/lib/shared/reminder_controller.dart:20` | `flutter/lib/application/reminder_platform.dart` |
| `flutter/lib/shared/reminder_controller.dart:13` | `flutter/lib/application/reminder_store.dart` |
| `flutter/lib/shared/reminder_controller.dart:15` | `flutter/lib/application/safe_change_notifier.dart` |
| `flutter/lib/shared/reminder_controller.dart:12` | `flutter/lib/application/service_capabilities.dart` |
| `flutter/lib/shared/reminder_rules.dart:1` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/shared/reminder_rules.dart:2` | `flutter/lib/application/school_rules.dart` |
| `flutter/lib/shared/reminder_scope.dart:5` | `flutter/lib/application/busy_gate.dart` |
| `flutter/lib/shared/reminder_scope.dart:6` | `flutter/lib/application/diagnostic_log.dart` |
| `flutter/lib/shared/reminder_scope.dart:8` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/shared/reminders.dart:4` | `flutter/lib/application/reminder_platform.dart` |
| `flutter/lib/shared/school_links.dart:1` | `flutter/lib/application/external_links.dart` |
| `flutter/lib/shared/school_timestamp.dart:1` | `flutter/lib/application/school_timestamp.dart` |
| `flutter/lib/shared/school_timestamp.dart:3` | `flutter/lib/application/school_timestamp.dart` |
| `flutter/lib/shared/task_agenda.dart:1` | `flutter/lib/application/local_tasks.dart` |
| `flutter/lib/startup_page.dart:4` | `flutter/lib/design/tokens/spacing.dart` |
| `flutter/lib/startup_page.dart:5` | `flutter/lib/design/tokens/typography.dart` |
| `flutter/lib/startup_page.dart:3` | `flutter/lib/widgets/ginkgo_mark.dart` |
| `flutter/lib/widgets/academic_widgets.dart:3` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/widgets/apple_controls.dart:4` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/widgets/apple_navigation.dart:3` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/widgets/apple_page_chrome.dart:3` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/widgets/apple_surfaces.dart:4` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/widgets/apple_surfaces.dart:5` | `flutter/lib/shared/app_preferences.dart` |
| `flutter/lib/widgets/apple_widgets.dart:14` | `flutter/lib/application/failure_message.dart` |
| `flutter/lib/widgets/collection_toolbar.dart:4` | `flutter/lib/application/collection_window.dart` |
| `flutter/lib/widgets/collection_toolbar.dart:5` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/widgets/course_range_page.dart:3` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/widgets/course_range_page.dart:5` | `flutter/lib/shared/course_visibility.dart` |
| `flutter/lib/widgets/date_tile.dart:2` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/widgets/desktop_content_frame.dart:3` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/widgets/desktop_feedback.dart:3` | `flutter/lib/design/tokens.dart` |
| `flutter/lib/widgets/desktop_picker_dialog.dart:4` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/widgets/desktop_split_pane.dart:7` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/widgets/diagnostic_hints.dart:4` | `flutter/lib/application/diagnostic_log.dart` |
| `flutter/lib/widgets/diagnostic_hints.dart:5` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/widgets/feature_intro.dart:2` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/widgets/filter_choices.dart:4` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/widgets/ginkgo_activity.dart:5` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/widgets/ginkgo_button.dart:3` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/widgets/ginkgo_button.dart:8` | `flutter/lib/design/tokens/buttons.dart` |
| `flutter/lib/widgets/ginkgo_icon_button.dart:4` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/widgets/ginkgo_icon_button.dart:7` | `flutter/lib/design/tokens/buttons.dart` |
| `flutter/lib/widgets/ginkgo_mark.dart:5` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/widgets/ginkgo_modal_sheet.dart:4` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/widgets/ginkgo_primitives.dart:3` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/widgets/ginkgo_visuals.dart:3` | `flutter/lib/design/tokens.dart` |
| `flutter/lib/widgets/loading_widgets.dart:4` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/widgets/long_page_scroll.dart:3` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/widgets/maintenance_scaffold.dart:4` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/widgets/metric_kit/compact_distribution_bar.dart:5` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/widgets/metric_kit/metric_hero_card.dart:3` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/widgets/metric_kit/metric_primitives.dart:3` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/widgets/motion_widgets.dart:3` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/widgets/press_feedback.dart:3` | `flutter/lib/design/tokens.dart` |
| `flutter/lib/widgets/public_information_page.dart:4` | `flutter/lib/application/refresh_section.dart` |
| `flutter/lib/widgets/public_information_page.dart:5` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/widgets/release_notes_view.dart:12` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/widgets/reminder_badge.dart:2` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/widgets/resource_meter.dart:3` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/widgets/school_links.dart:2` | `flutter/lib/application/external_links.dart` |
| `flutter/lib/widgets/school_links.dart:3` | `flutter/lib/shared/school_links.dart` |
| `flutter/lib/widgets/school_links.dart:5` | `flutter/lib/shared/school_links.dart` |
| `flutter/lib/widgets/sensitive_balance_chrome.dart:3` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/widgets/spoc_visuals.dart:5` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/widgets/status_chip.dart:3` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/widgets/summary_strip.dart:3` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/widgets/verified_route_label.dart:4` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/widgets/verified_route_label.dart:5` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/widgets/visual_section.dart:3` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/workspace/desktop_command_palette.dart:7` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/workspace/desktop_command_palette.dart:8` | `flutter/lib/widgets/motion_widgets.dart` |
| `flutter/lib/workspace/desktop_sidebar_panel.dart:6` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/workspace/desktop_sidebar_panel.dart:7` | `flutter/lib/widgets/ginkgo_icon_button.dart` |
| `flutter/lib/workspace/desktop_sidebar_panel.dart:8` | `flutter/lib/widgets/motion_widgets.dart` |
| `flutter/lib/workspace/desktop_workspace_shell.dart:16` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/workspace/desktop_workspace_shell.dart:17` | `flutter/lib/application/platform_actions.dart` |
| `flutter/lib/workspace/desktop_workspace_shell.dart:7` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/workspace/desktop_workspace_shell.dart:18` | `flutter/lib/mirror_service.dart` |
| `flutter/lib/workspace/desktop_workspace_shell.dart:8` | `flutter/lib/widgets/desktop_content_frame.dart` |
| `flutter/lib/workspace/desktop_workspace_sidebar.dart:4` | `flutter/lib/application/session_reauth.dart` |
| `flutter/lib/workspace/desktop_workspace_sidebar.dart:5` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/workspace/desktop_workspace_sidebar.dart:6` | `flutter/lib/shared/reminders.dart` |
| `flutter/lib/workspace/desktop_workspace_sidebar.dart:7` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/workspace/desktop_workspace_sidebar.dart:8` | `flutter/lib/widgets/ginkgo_mark.dart` |
| `flutter/lib/workspace/mobile_workspace_shell.dart:8` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/workspace/mobile_workspace_shell.dart:9` | `flutter/lib/application/platform_actions.dart` |
| `flutter/lib/workspace/mobile_workspace_shell.dart:6` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/workspace/mobile_workspace_shell.dart:10` | `flutter/lib/mirror_service.dart` |
| `flutter/lib/workspace/mobile_workspace_shell.dart:13` | `flutter/lib/shared/reminders.dart` |
| `flutter/lib/workspace/mobile_workspace_shell.dart:12` | `flutter/lib/widgets/reminder_badge.dart` |
| `flutter/lib/workspace/more_hub_cards.dart:3` | `flutter/lib/application/service_health.dart` |
| `flutter/lib/workspace/more_hub_cards.dart:4` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/workspace/more_hub_cards.dart:5` | `flutter/lib/widgets/ginkgo_visuals.dart` |
| `flutter/lib/workspace/more_page.dart:3` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/workspace/more_page.dart:4` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/workspace/more_page.dart:5` | `flutter/lib/application/platform_actions.dart` |
| `flutter/lib/workspace/more_page.dart:6` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/workspace/more_page.dart:7` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/workspace/more_page.dart:8` | `flutter/lib/widgets/filter_choices.dart` |
| `flutter/lib/workspace/service_directory.dart:3` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/workspace/service_directory.dart:5` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/workspace/service_directory.dart:4` | `flutter/lib/application/platform_actions.dart` |
| `flutter/lib/workspace/service_directory.dart:6` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/workspace/service_directory.dart:7` | `flutter/lib/shared/reminders.dart` |
| `flutter/lib/workspace/service_directory.dart:8` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/workspace/service_directory.dart:9` | `flutter/lib/widgets/ginkgo_visuals.dart` |
| `flutter/lib/workspace/service_search.dart:2` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/workspace/service_search.dart:3` | `flutter/lib/widgets/apple_widgets.dart` |
| `flutter/lib/workspace/service_search.dart:5` | `flutter/lib/widgets/school_links.dart` |
| `flutter/lib/workspace/workspace_back_guard.dart:6` | `flutter/lib/application/safe_change_notifier.dart` |
| `flutter/lib/workspace/workspace_back_guard.dart:7` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/workspace/workspace_back_guard.dart:8` | `flutter/lib/widgets/motion_widgets.dart` |
| `flutter/lib/workspace/workspace_catalog.dart:17` | `flutter/lib/application/graduate.dart` |
| `flutter/lib/workspace/workspace_catalog.dart:4` | `flutter/lib/features/academic/academic_hub_page.dart` |
| `flutter/lib/workspace/workspace_catalog.dart:5` | `flutter/lib/features/bhpan/bhpan_page.dart` |
| `flutter/lib/workspace/workspace_catalog.dart:6` | `flutter/lib/features/bykc/bykc_page.dart` |
| `flutter/lib/workspace/workspace_catalog.dart:8` | `flutter/lib/features/campus/campus_activities_page.dart` |
| `flutter/lib/workspace/workspace_catalog.dart:7` | `flutter/lib/features/campus_card/campus_card_page.dart` |
| `flutter/lib/workspace/workspace_catalog.dart:12` | `flutter/lib/features/career/career_events_page.dart` |
| `flutter/lib/workspace/workspace_catalog.dart:13` | `flutter/lib/features/cgyy/cgyy_page.dart` |
| `flutter/lib/workspace/workspace_catalog.dart:9` | `flutter/lib/features/checkin/checkin_page.dart` |
| `flutter/lib/workspace/workspace_catalog.dart:10` | `flutter/lib/features/classroom/classroom_page.dart` |
| `flutter/lib/workspace/workspace_catalog.dart:11` | `flutter/lib/features/cloud_print/cloud_print_page.dart` |
| `flutter/lib/workspace/workspace_catalog.dart:14` | `flutter/lib/features/evaluation/evaluation_page.dart` |
| `flutter/lib/workspace/workspace_catalog.dart:1` | `flutter/lib/features/exercise/exercise_page.dart` |
| `flutter/lib/workspace/workspace_catalog.dart:15` | `flutter/lib/features/finance/finance_page.dart` |
| `flutter/lib/workspace/workspace_catalog.dart:19` | `flutter/lib/features/grades/grades_page.dart` |
| `flutter/lib/workspace/workspace_catalog.dart:16` | `flutter/lib/features/graduate/graduate_page.dart` |
| `flutter/lib/workspace/workspace_catalog.dart:20` | `flutter/lib/features/homework/homework_page.dart` |
| `flutter/lib/workspace/workspace_catalog.dart:22` | `flutter/lib/features/learning/learning_page.dart` |
| `flutter/lib/workspace/workspace_catalog.dart:18` | `flutter/lib/features/library/library_loans_page.dart` |
| `flutter/lib/workspace/workspace_catalog.dart:21` | `flutter/lib/features/library/library_page.dart` |
| `flutter/lib/workspace/workspace_catalog.dart:23` | `flutter/lib/features/network_account/network_account_page.dart` |
| `flutter/lib/workspace/workspace_catalog.dart:24` | `flutter/lib/features/notices/notices_page.dart` |
| `flutter/lib/workspace/workspace_catalog.dart:25` | `flutter/lib/features/schedule/schedule_page.dart` |
| `flutter/lib/workspace/workspace_catalog.dart:26` | `flutter/lib/features/schedule/schedule_widgets.dart` |
| `flutter/lib/workspace/workspace_catalog.dart:30` | `flutter/lib/features/settings/network_diagnostics_page.dart` |
| `flutter/lib/workspace/workspace_catalog.dart:31` | `flutter/lib/features/settings/settings_page.dart` |
| `flutter/lib/workspace/workspace_catalog.dart:28` | `flutter/lib/features/shuttle/shuttle_page.dart` |
| `flutter/lib/workspace/workspace_catalog.dart:32` | `flutter/lib/features/tasks/tasks_page.dart` |
| `flutter/lib/workspace/workspace_catalog.dart:33` | `flutter/lib/features/today/today_page.dart` |
| `flutter/lib/workspace/workspace_catalog.dart:34` | `flutter/lib/features/undergraduate/undergraduate_page.dart` |
| `flutter/lib/workspace/workspace_connection_frame.dart:8` | `flutter/lib/application/session_reauth.dart` |
| `flutter/lib/workspace/workspace_connection_frame.dart:9` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/workspace/workspace_connection_frame.dart:3` | `flutter/lib/widgets/desktop_content_frame.dart` |
| `flutter/lib/workspace/workspace_connection_frame.dart:10` | `flutter/lib/widgets/ginkgo_button.dart` |
| `flutter/lib/workspace/workspace_connection_frame.dart:11` | `flutter/lib/widgets/motion_widgets.dart` |
| `flutter/lib/workspace/workspace_shell.dart:10` | `flutter/lib/app/ginkgo_app.dart` |
| `flutter/lib/workspace/workspace_shell.dart:28` | `flutter/lib/app/ginkgo_app.dart` |
| `flutter/lib/workspace/workspace_shell.dart:3` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/workspace/workspace_shell.dart:4` | `flutter/lib/application/platform_actions.dart` |
| `flutter/lib/workspace/workspace_shell.dart:5` | `flutter/lib/application/session_reauth.dart` |
| `flutter/lib/workspace/workspace_shell.dart:22` | `flutter/lib/application/startup_update_controller.dart` |
| `flutter/lib/workspace/workspace_shell.dart:29` | `flutter/lib/design/ginkgo_theme.dart` |
| `flutter/lib/workspace/workspace_shell.dart:12` | `flutter/lib/infrastructure/course_visibility_file_store.dart` |
| `flutter/lib/workspace/workspace_shell.dart:14` | `flutter/lib/infrastructure/native_navigation_links.dart` |
| `flutter/lib/workspace/workspace_shell.dart:13` | `flutter/lib/infrastructure/native_reminder_platform.dart` |
| `flutter/lib/workspace/workspace_shell.dart:11` | `flutter/lib/infrastructure/reminder_store.dart` |
| `flutter/lib/workspace/workspace_shell.dart:15` | `flutter/lib/infrastructure/serial_reminder_platform.dart` |
| `flutter/lib/workspace/workspace_shell.dart:16` | `flutter/lib/infrastructure/task_storage.dart` |
| `flutter/lib/workspace/workspace_shell.dart:18` | `flutter/lib/mirror_service.dart` |
| `flutter/lib/workspace/workspace_shell.dart:7` | `flutter/lib/shared/app_preferences.dart` |
| `flutter/lib/workspace/workspace_shell.dart:8` | `flutter/lib/shared/course_visibility.dart` |
| `flutter/lib/workspace/workspace_shell.dart:20` | `flutter/lib/shared/query_cache_scope.dart` |
| `flutter/lib/workspace/workspace_shell.dart:21` | `flutter/lib/shared/reminders.dart` |
| `flutter/lib/workspace/workspace_shell.dart:9` | `flutter/lib/widgets/diagnostic_hints.dart` |
| `flutter/lib/workspace/workspace_shell_controller.dart:5` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/workspace/workspace_shell_controller.dart:6` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/workspace/workspace_shell_controller.dart:7` | `flutter/lib/application/platform_actions.dart` |
| `flutter/lib/workspace/workspace_shell_controller.dart:8` | `flutter/lib/application/session_memory_cache.dart` |
| `flutter/lib/workspace/workspace_shell_controller.dart:9` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/workspace/workspace_shell_controller.dart:10` | `flutter/lib/shared/app_preferences.dart` |
| `flutter/lib/workspace/workspace_shell_controller.dart:11` | `flutter/lib/shared/reminders.dart` |
| `flutter/lib/workspace/workspace_shortcut_preferences.dart:7` | `flutter/lib/application/safe_change_notifier.dart` |
| `flutter/lib/workspace/workspace_shortcut_preferences.dart:8` | `flutter/lib/application/serial_queue.dart` |
| `flutter/lib/workspace/workspace_shortcuts.dart:3` | `flutter/lib/design/apple_design.dart` |
| `flutter/lib/workspace/workspace_shortcuts.dart:4` | `flutter/lib/widgets/ginkgo_visuals.dart` |
| `flutter/lib/workspace/workspace_shortcuts.dart:5` | `flutter/lib/widgets/visual_section.dart` |
| `flutter/lib/workspace/workspace_tab_transition.dart:3` | `flutter/lib/design/tokens/motion.dart` |
| `flutter/lib/workspace/workspace_types.dart:3` | `flutter/lib/application/contracts.dart` |
| `flutter/lib/workspace/workspace_types.dart:4` | `flutter/lib/application/mirror_service.dart` |
| `flutter/lib/workspace/workspace_types.dart:5` | `flutter/lib/application/platform_actions.dart` |
| `flutter/lib/workspace/workspace_types.dart:6` | `flutter/lib/application/service_capabilities.dart` |

## Rust workspace 依赖（Cargo metadata）

通过 --no-deps --offline --locked 读取声明；包含 normal/dev/build，未展开 feature/target 条件。

| crate | 项目依赖 | 类型 | 条件 |
| --- | --- | --- | --- |
| `ginkgo_core` | `ginkgo_domain` | normal | `all` |
| `ginkgo_flutter_bridge` | `ginkgo_core` | normal | `all` |
| `ginkgo_flutter_bridge` | `ginkgo_runtime` | normal | `all` |
| `ginkgo_runtime` | `ginkgo_core` | normal | `all` |
| `ginkgo_runtime` | `ginkgo_upstream` | normal | `all` |
| `ginkgo_upstream` | `ginkgo_domain` | normal | `all` |


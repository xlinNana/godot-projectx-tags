# ProjectX Tags

独立的游戏 Tag 附属插件，不依赖 FSM 或蓝图源码。将 `addons/projectx_tags` 复制到工程后，在 **项目 → 项目设置 → 插件** 中启用 **ProjectX Tags**。

通过 **项目 → 工具 → Tag 管理** 打开独立窗口。可以搜索、新增、重命名和删除 Tag。每次修改立即保存到 `res://data/projectx_tags.json`，窗口提供撤销与重做；输入框内的快捷键优先编辑文字。建议将此 JSON 文件一起纳入版本管理。

每个 Tag 使用稳定的随机 ID，名称可以修改，已有轨道引用会同步显示新名称。删除 Tag 后引用失效，轨道会提示重新选择；撤销删除会恢复原 ID。新增同名 Tag 不会接管已删除的旧引用。

启用本插件后，战斗编辑器的 Timeline 才允许新增或粘贴 Tag 轨道及其区间。关闭或移除插件时，战斗编辑器继续支持其他轨道；已有 Tag 数据保留。只有使用 Tag 引用的动作需要安装此插件才能验证并执行。运行时只需要插件文件与数据，不需要开启编辑器窗口。

JSON 数据由本插件的 `EditorExportPlugin` 自动加入导出包，导出工程时应保持插件启用。数据不存在时目录视为空；第一次新增 Tag 时创建文件。JSON 格式错误不会被新增或重命名操作覆盖，管理窗口会显示具体错误。

`catalog.gd` 提供静态 API：`get_tags()`、`get_tag_name(id)`、`has_tag(id)`、`add_tag(name)`、`rename_tag(id, name)`、`remove_tag(id)`、`get_last_error()`。`restore(tags)` 和 `reload_catalog()` 用于管理窗口的撤销与外部文件刷新。所有写入返回成功状态，失败原因通过 `get_last_error()` 读取。名称区分大小写、自动去除首尾空格、禁止空白或重复名称，也不能与目录中的 Tag ID 相同。

编辑器用 `Engine` 元数据发布可选集成：`projectx_tags_enabled` 标识启用状态，`projectx_tags_open_manager` 是打开管理窗口的 `Callable`。管理变更后向 `projectx_fsm_editor` 组中实现 `refresh_tag_catalog()` 的编辑器发送刷新通知。

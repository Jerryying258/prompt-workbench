# Prompt Workbench · 个人增强版

基于原作者 [Overstar66/prompt-workbench](https://github.com/Overstar66/prompt-workbench) 二次修改的本地动漫插画提示词工作台。

原项目的完整介绍、功能演示、安装教程、常见问题和更新记录，请前往[原作者仓库](https://github.com/Overstar66/prompt-workbench)查看。

## 新增功能

- 整合 Prompt Forge 数据：加入 **970 条标签、590 个角色和 106 个画师标签**。
- 扩充本地角色库：当前包含 **19,220 条标签和 3,620 个角色条目**。
- 补充角色外观信息：新增角色保留中文名、来源作品、发色、瞳色和服装等数据。
- 增加 Anima 与 Krea2 提示词适配，同时保留原有 MOSS、WAI、Pony 输出。
- 支持直接读取 ComfyUI WD14 Tagger 的 ONNX 模型和标签表，并增加图反推状态检测。

## 优化内容

- 将 Prompt Forge 标签归入原有的 `角色 / 外形 / 服装 / 动作 / 道具 / 场景 / 自定义` 分类，不再增加独立顶层分类。
- 统一 Prompt Forge 标签的 NSFW 标记，使其跟随工作台原有的前后端开关。
- API 扩写会携带命中的中文名、英文标签和分类信息，减少扩写内容偏离原意。
- Anima 使用 `@画师名` 语法；Krea2 将画师描述为 `in the style of ...`；MOSS 输出中文自然语言并排除画师专用语法。
- 优化 WD14 模型配置，可直接复用 ComfyUI 已下载的模型，不要求 ComfyUI 同时运行。
- 重写 Windows 安装和启动脚本，兼容 PowerShell 5.1、64 位 Python，并支持自动探测 Python 与 WD14 模型目录。
- 将本机路径、API 配置和运行产物移出仓库，只保留通用示例与部署文档。

## 主要文件

| 文件 | 作用 |
|---|---|
| `app.py` | 本地 HTTP 服务、接口路由、扩写和提示词生成入口 |
| `parse_mod.py` | 中英文标签解析、角色识别与外观补全 |
| `gen_mod.py` | MOSS、WAI、Pony、Anima、Krea2 提示词拼装及负向适配 |
| `expand_mod.py` | API、Ollama 与模板扩写及降级处理 |
| `wd14_mod.py` | WD14 ONNX 图片反推与模型状态检测 |
| `static/index.html` | 工作台页面结构 |
| `static/app.js` | 前端交互、词库选择、角色编辑与结果展示 |
| `tags_cn.json` | 标签主库、分类、作品与 NSFW 元数据 |
| `chars_app.json` | 工作台内置角色及其外观数据 |
| `chars_extra.json` | Prompt Forge 整合后补充的角色与外观数据 |
| `tools/integrate_promptforge_data.py` | Prompt Forge 标签和角色的分类映射与导入脚本 |
| `tools/promptforge_source.json` | Prompt Forge 原始数据快照 |
| `docs/PROMPTFORGE_INTEGRATION.md` | 分类映射、NSFW 规则与多模型适配说明 |
| `docs/ENVIRONMENT.md` | 运行环境、依赖版本与本地配置说明 |
| `install.ps1` | Windows 环境检测、依赖安装与本地配置 |
| `launch.ps1` | 工作台启动、Python 选择与服务拉起 |

## 来源与许可

核心项目与原始设计来自 [Overstar66](https://github.com/Overstar66)。本项目沿用 MIT 许可证，详见 [LICENSE](LICENSE)。

词库、角色、模型与作品名称版权归各自权利人所有；本项目为非官方同人工具，仅供个人学习与创作。

# Prompt Forge 数据整合

Prompt Forge 的标签与角色已经写入提示词工作台原生数据文件，不再作为独立顶层分类运行。

## 分类映射

标签统一进入原工作台的 `角色 / 外形 / 服装 / 动作 / 道具 / 场景` 分类，来源的细分名称保存在 `sub` 字段：

| 原分类 | 包含的来源细类 |
|---|---|
| 外形 | 质量与风格、画师、人物基础、身材、发型、面部、表情、怪物、NSFW 身体、MOSS 画面词 |
| 服装 | 服饰、配饰、NSFW 服装 |
| 动作 | 姿势动作、文本动作、NSFW 姿势动作 |
| 道具 | 日常道具、NSFW 玩法道具 |
| 场景 | 构图、镜头、光影、环境、天气 |
| 角色 | 原角色库未收录的角色，按作品名作为子分类 |

不新增顶层分类，标签可以继续使用原工作台的搜索、收藏、拖拽分类、角色框、随机选择和历史记录。

## NSFW

- 成人标签写入 `nsfw: true`，关闭 NSFW 时由原前端过滤，不会进入正向生成。
- 后端生成时再次根据词库 `nsfw` 标记过滤，避免绕过前端。
- 扩写清洗会把来源中的 NSFW 姿势动作和玩法道具视为露骨内容；关闭 NSFW 时不引用这些扩写提示。
- `safe` 保持安全标签；`sensitive / nsfw / explicit` 跟随 NSFW 开关。

## 模型输出适配

- WAI / NoobAI 与 Pony 使用普通标签名。
- Anima 输出对来源画师使用原生 `@画师名` 语法。
- MOSS 输出使用中文自然语言，并排除画师专用语法。
- Krea2 将画师放入 `in the style of ...` 描述，而不是当作场景标签。
- API 扩写会收到原文命中的词库中文词、英文标签及分类，作为必须保留的语义参考。

## 数据文件

- `tags_cn.json`：已集成标签及分类、NSFW 状态。
- `chars_extra.json`：只补入原先不存在的角色，保留外观、作品和中文名。
- `tools/promptforge_source.json`：导入源快照，仅用于维护，不再由运行中的工作台加载。
- `tools/integrate_promptforge_data.py`：幂等归类与角色写入脚本。
- `tools/verify_promptforge_integration.py`：分类、NSFW、解析、模型输出和角色验收。

重新执行导入：

```powershell
python tools/integrate_promptforge_data.py
python tools/verify_promptforge_integration.py
```

重新执行导入只会增加缺失词条；已存在标签和角色保持原工作台数据优先。

## 图反推

`wd14_mod.py` 通过 `wd14_config.json` 读取 ComfyUI WD14 Tagger 的 `models` 目录。配置文件不会被 Git 跟踪；可参考 `wd14_config.example.json`。如果 ComfyUI 节点使用默认模型，需要目录内同时存在：

- `wd-v1-4-moat-tagger-v2.onnx`
- `wd-v1-4-moat-tagger-v2.csv`

工作台启动后可直接读取这两个文件，不要求 ComfyUI 同时在运行。图反推仍使用工作台自己的 `tags_cn.json` 做中英映射和分类。

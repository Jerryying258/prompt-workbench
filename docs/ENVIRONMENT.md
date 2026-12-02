# 运行环境与兼容范围

本页描述项目可复现的通用运行条件，不记录具体设备、用户目录或本机安装路径。

## 支持范围

| 组件 | 兼容范围 |
|---|---|
| 操作系统 | Windows 10 / 11，64 位 |
| Python | 3.10–3.12 推荐；已验证 3.8 64 位 |
| Pillow | 10.0 或更高 |
| NumPy | Python 3.8 使用 1.24.4；其他支持版本使用 1.24–1.x |
| onnxruntime | 1.19 或与 Python 版本兼容的版本 |
| 浏览器 | Chromium 内核，如 Edge 或 Chrome |
| ComfyUI | 可选；用于复用 WD14 Tagger 模型或生图 |
| DeepSeek-compatible API | 可选；用于扩写与润色 |
| Ollama | 可选；用于本地扩写 |

## Python

- 安装向导优先读取 `python_path.txt`，否则自动查找 64 位 Python。
- 安装向导支持 Python 3.8、3.10、3.11、3.12。
- 32 位 Python 不受支持，因为 onnxruntime 无法可靠加载。
- Python 3.8 会自动使用 NumPy 1.24.4。
- 其他版本使用 `numpy>=1.24,<2`，避免 NumPy 2.x 的兼容性变化。

## 依赖

必需：

- Python 标准库
- Pillow
- NumPy
- onnxruntime
- WD14 `.onnx` 模型与同名 `.csv` 标签表

可选：

- DeepSeek-compatible API Key
- Ollama 与本地语言模型
- ComfyUI

图反推只读取 WD14 模型和标签表，不要求 ComfyUI 同时运行。

## 本地配置

以下文件只用于当前安装，不应该提交到 Git：

| 文件 | 作用 |
|---|---|
| `python_path.txt` | 指定工作台 Python |
| `wd14_config.json` | 指定 WD14 模型目录 |
| `api_config.json` | API 地址、模型和 Key |
| `custom_chars.json` | 用户自定义角色 |

仓库只保留 `api_config.example.json`、`wd14_config.example.json` 等不含个人值的示例。

## 资源和网络

- WD14 模型约 311 MiB，建议至少预留 1 GiB 可用内存用于推理。
- 工作台默认只监听回环地址，不应直接暴露到公网。
- 纯本地的词库、角色和模板流程不需要联网。
- API、Ollama、图反推模型下载和 ComfyUI 出图属于可选联网或外部服务环节。

## 启动与验证

```powershell
# 安装，不自动启动
powershell -NoProfile -ExecutionPolicy Bypass -File install.ps1 -Mode 3 -NoLaunch

# 启动
powershell -NoProfile -ExecutionPolicy Bypass -File launch.ps1

# 自检
python tools/verify_promptforge_integration.py
python tools/verify_wd14_integration.py
```

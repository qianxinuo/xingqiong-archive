# 构建与本地数据准备

本仓库只包含程序与开源字体。为了使应用可以运行，需要使用者在本机准备数据与媒体。以下为通用步骤，不提供任何受版权保护内容的下载地址或提取方法。

## 1. 环境

- Godot **4.8 stable**（Windows x64，GL Compatibility 即可）
- Windows 10/11 x64
- PowerShell 7（推荐；Windows PowerShell 5.1 也可）
- .NET Framework 4.x 自带的 `C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe`（安装器构建）
- 可选：本机安装 FFmpeg（仅外置媒体生成 720p60 净版离线副本时需要）

## 2. 准备本地运行数据

在 `godot/data/` 与 `godot/assets/` 下放置你自行准备或生成的数据（这些路径均已加入 `.gitignore`，不会提交）：

| 路径 | 用途 |
| --- | --- |
| `godot/data/story.json` | 八类剧情档案：任务、篇章、段落（对白/旁白/线索） |
| `godot/data/story_flow.json` | 全流程体验馆的流程分段与节点映射 |
| `godot/data/flow_cues.json` | 流程节点与本地影像的插入关系 |
| `godot/data/cg_manifest.json` | 内置影像图鉴元数据 |
| `godot/data/subtitles.json` | 官方字幕时间轴（可有可无） |
| `godot/assets/cg/` | 内置影像与本机海报 |
| `godot/data/books.json` | 星轨书库：书籍、分卷、正文、封面/插图引用 |
| `godot/assets/books/` | 书籍封面与插图 |
| `godot/data/external_cg.json` | 由本地外置媒体库生成或维护的目录缓存 |

Web 静态版需要 `app/data/story-data.js`；其生成脚本与数据均不在仓库中提供。

### 外置章节影库

默认根目录为应用用户数据目录下的 `media_library`，可用环境变量 `XINGQIONG_LIBRARY_ROOT` 覆盖。目录中放置使用者合法拥有的本地 MP4 文件，命名中包含版本号（如 `4.2`）与集数时可被目录生成器识别；识别后的目录缓存保存在 `external_cg.json`。首次播放某条目时，应用调用本机 FFmpeg 在同目录的 `sanitized/library/` 生成带水印遮罩的 720p60 离线副本，再交给系统播放器。FFmpeg 的查找可用 `XINGQIONG_FFMPEG` 覆盖。

## 3. 导入与运行

```powershell
godot --headless --path godot --import
godot --path godot
```

若只需验证脚本可加载（未放置数据时界面为空状态），仍可执行 `--headless --import` 检查语法与资源导入。

## 4. 导出 Windows 应用

`godot/export_presets.cfg` 已配置导出的相对路径为 `../build/windows/XingQiongJiShi.exe`，嵌入 PCK，包含 `*.json,*.ogv,*.ttf,*.otf,*.jpg,*.png,*.svg`，排除 `tests/*`。

```powershell
godot --headless --path godot --import
godot --path godot --export-release "Windows Desktop" build/windows/XingQiongJiShi.exe
```

> 导出时不要覆盖 `APPDATA`；仅将 `TMP`/`TEMP` 指向可写目录即可，否则 Godot 无法找到导出模板。若数据/媒体体积较大，请确保导出前本地数据已就绪。

## 5. 构建安装器

```powershell
pwsh -File installer/build.ps1
```

脚本使用系统 `csc.exe` 编译卸载器与安装器，并把导出的 exe、说明文件与许可文件打包为 `星穹纪事-Setup-4.8.0.exe`。请保持导出路径为上面的相对路径（`build/windows/XingQiongJiShi.exe`）。

静默安装参数（便于自动化测试）：

```text
星穹纪事-Setup-4.8.0.exe /S /D=C:\your\install\dir [/CREATE_DESKTOP=0] [/CREATE_STARTMENU=1] [/LAUNCH=0]
```

卸载时请等待 1–2 秒让卸载器释放文件锁；安装器会写入卸载注册表项并保留用户存档目录。

## 6. Web 静态版

`app/` 为独立静态阅读器。将自行生成的数据文件放到 `app/data/` 后，用任意静态文件服务器托管 `app/` 即可；不使用任何外部 CDN 或在线接口。

## 7. 回归建议

仓库不随附数据与测试资产。如需加回测试，可在本地 `godot/tests/` 放置测试脚本，并通过 `--path godot --script res://tests/xxx.gd` 运行；这些测试与本地数据不应提交到公开仓库。

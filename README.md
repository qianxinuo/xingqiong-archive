# 星穹纪事 · 星穹铁道离线阅览器

独立制作的 **Godot 4.8 原生桌面应用**与 **静态 Web 阅读版**，面向个人离线阅览场景。源码采用 MIT License，**仓库仅包含程序代码、界面图标、字体子集与许可文本，不包含任何游戏剧情、影像、截图、书籍正文、封面或插图等权利内容**。运行所需的文本与媒体由使用者在本地自行准备。

> 本项目为非官方独立作品，与游戏、书籍等内容的权利方无关联，也未获其授权或认可。请仅将程序用于个人学习、离线阅览，并自行承担所导入内容的合规责任。

## 功能概览

- **档案阅读**：八个篇章分类、章节与任务列表、角色/对白/旁白检索、称谓与字号切换、收藏、最近阅读与进度保存。
- **全流程体验馆**：把剧情正文自动串成连续放映——按文字长度自动停留、手动上一句/下一句、从头播放、独立续播；章节节点自动插入本地过场映像，过场结束后回到正文，可跳过或暂停。
- **星轨放映厅**：统一管理原始影像图鉴与**外置章节影库**。外置影库按世界与版本筛选、标题/章节全文搜索；首次播放时调用本机 FFmpeg 在本地生成 720p60 净版离线副本（统一遮罩画面角落水印），再交给系统播放器；原始外部文件保持不变。
- **星轨书库**：本地书籍库支持书名/正文/分卷检索、多卷切换、插图查看、字号调节、收藏与阅读进度。
- **我的典藏**：阅览等级、阅历与徽章。
- **完全离线**：无需账号，不联网、不上传、不含遥测。

## 工程结构

```text
app/                   静态 Web 阅读版（独立运行；数据需自行准备）
godot/
  project.godot        Godot 4.8 工程配置
  scenes/main.tscn     主场景
  src/*.gd             界面、数据加载、流程、媒体播放与存档逻辑
  assets/icons/        自绘 SVG 图标
  assets/fonts/        四款 Noto 字体字符子集及 OFL 许可
  data/                运行时数据（不在仓库内）
  assets/cg/           内置影像与海报（不在仓库内）
  assets/books/        书籍封面与插图（不在仓库内）
installer/             自研 Windows 安装器与卸载器源码（.NET Framework）
docs/BUILDING.md       构建与本地数据准备说明
UPDATE_NOTES.md        本次更新说明
THIRD_PARTY_NOTICES.md 第三方许可与素材说明
LICENSE                MIT License
```

## 本地数据约定

为满足“源码仓库不含权利内容”，下列运行数据与媒体**不会**随 Git 仓库提供，需要使用者自行准备：

- `godot/data/story.json`、`story_flow.json`、`flow_cues.json`：剧情、流程分段与过场插入节点。
- `godot/data/cg_manifest.json`、`subtitles.json`：本地影像图鉴与官方字幕时间轴。
- `godot/data/external_cg.json`：外置章节影库目录（可由本地媒体库生成，格式见下）。
- `godot/data/books.json` 与 `godot/assets/books/`：离线书籍正文、封面与插图。
- `godot/assets/cg/`：本地内置影像与海报。
- `app/data/story-data.js`：Web 版剧情数据。

外置影库根目录默认位于应用用户数据目录下的 `media_library`，也可以通过环境变量 `XINGQIONG_LIBRARY_ROOT` 指向包含 MP4 的本地文件夹。首次运行时应用只扫描本地目录，不请求网络。FFmpeg 可通过 `XINGQIONG_FFMPEG` 指定；未指定时使用系统 PATH 或同目录可用工具。

## 构建

环境需求：Godot **4.8 stable**、Windows 10/11 x64；构建安装器需要 Windows 自带的 .NET Framework 4.x `csc.exe`；生成外置影库离线副本需要本机已安装的 FFmpeg。详细步骤见 [docs/BUILDING.md](docs/BUILDING.md)。

```powershell
# 1. 导入工程（首次可让 Godot 生成缓存）
godot --headless --path godot --import

# 2. 准备本地数据/字体之外的内容后，使用 Windows Desktop 预设导出
godot --path godot --export-release "Windows Desktop" build/windows/XingQiongJiShi.exe

# 3. 编译安装器（PowerShell 7 或 Windows PowerShell）
pwsh -File installer/build.ps1
```

Web 版为纯静态页面：`app/index.html`、`app/assets/` 与自行准备的 `app/data/story-data.js`，用任意静态服务器或本地文件打开即可。

## 许可与声明

- 本仓库原创源码与图标：MIT License，见 [LICENSE](LICENSE)。
- Godot Engine、Noto 字体等第三方组件：见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。
- FFmpeg 不随本项目分发，由使用者自行安装并从系统调用。
- 本程序不提供、不缓存、不内嵌任何游戏剧情或第三方书籍内容；导入内容的使用与分发风险由使用者自行承担。

更新记录见 [UPDATE_NOTES.md](UPDATE_NOTES.md)。

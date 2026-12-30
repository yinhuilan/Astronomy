# Astronomy · 星空照片标注

[星空照片标注](./天文/annotate-night-sky/SKILL.md) 是一个 Codex 技能。给它一张星空、银河或堆栈成片，就能在原有构图上标出天体，另存**高清 JPG 标注图**和**离线 HTML 互动星图**。技能自带星表，在本地匹配星点。

## 快速开始

下面两段分别用于安装和使用。点击代码块右上角的复制按钮，粘贴到 **Codex 对话框**发送即可。

### 1. 安装技能（首次使用）

```text
请使用 $skill-installer 从 GitHub 安装星空照片标注技能。
仓库：yinhuilan/Astronomy
路径：天文/annotate-night-sky

请检查 Python 3、NumPy、Pillow、Node.js、Playwright 和 Chrome 或 Chromium 是否可用，帮我配置缺失的依赖。若已安装同名技能，请保留现有版本。完成后告诉我检查结果。
```

### 2. 上传照片并生成星图

安装完成后，新建一个 Codex 对话，附上自己的星空照片或提供本地文件路径，再发送下面这段话。首次体验建议选用星点清晰、保留完整构图的高质量 JPEG。

```text
请用 $annotate-night-sky 标注这张星空照片。
先用参考星校准并核对位置，再标出星云、星系、星团、星座和主要亮星。
用中文名称和常用天体编号标注，画出星座连线，避开地景和山脊。
只知道星表位置、照片中难以辨认的目标，请放在默认关闭的暗弱目标图层。
请保留原片，另存高清 JPG 标注图和可离线打开的 HTML 互动星图，并告诉我文件保存在哪里。
```

### 3. 查看结果

打开 JPG 查看整张标注图。用浏览器打开 HTML，点击名称定位天体，滚轮或双指缩放，拖动画面平移。点击「看原图」可对照无标注底图。

| 图层 | 内容 |
| --- | --- |
| 星系与星云 | 中文名、目录编号、定位圈和引线 |
| 星座、亮星与星团 | 星座连线、名称与辨认提示 |
| 暗弱目标 | 虚线标示星表位置，互动版默认关闭 |

互动图会内嵌 JPEG。分享 HTML 前，请检查照片是否包含不想公开的拍摄地点等元数据。

## 手动安装（可选）

1. 点击仓库首页的 **Code → Download ZIP**，或[直接下载 ZIP](https://github.com/yinhuilan/Astronomy/archive/refs/heads/main.zip)。
2. 解压后进入「天文」目录，将整个 `annotate-night-sky` 文件夹复制到下表对应的目录。保留其中的脚本、星表和模板。
3. 确认目录结构为 `skills/annotate-night-sky/SKILL.md`。若已存在同名技能，先备份再决定是否替换。
4. 新建 Codex 对话，检查下方运行依赖，然后按第 2 步上传照片并使用。

| 系统 | 默认技能目录 |
| --- | --- |
| macOS / Linux | `~/.codex/skills/` |
| Windows | `%USERPROFILE%\.codex\skills\` |

如果设置过 `CODEX_HOME`，请使用该目录下的 `skills` 文件夹。

<details>
<summary>macOS / Linux 命令行安装</summary>

在解压后的仓库根目录执行以下命令。若已经安装同名技能，命令会保留现有版本。

```sh
skills="${CODEX_HOME:-$HOME/.codex}/skills"
mkdir -p "$skills"
if [ ! -e "$skills/annotate-night-sky" ]; then
  cp -R "天文/annotate-night-sky" "$skills/"
fi
```

</details>

## 环境与适用范围

- 星点测量和投影使用 Python 3、NumPy、Pillow。互动图导出使用 Node.js。高清 JPG 还需要 Playwright 和 Chrome 或 Chromium。
- 内置脚本适合能辨认参考星的直线投影星空照片。需要先由 Codex 识别参考星，或利用已有的天球坐标解。鱼眼、拼接或过窄视场可能需要其他解算方式。
- 星座连线用于认星。定位圈不代表天体实际范围。仅凭星表坐标无法确认照片记录到了暗弱目标的细节。

参见[工作流程与参数示例](./天文/annotate-night-sky/references/workflow.md)和[星表来源及授权](./天文/annotate-night-sky/assets/SOURCES.md)。D3-Celestial 的许可声明随包附带。OpenNGC 星表及其衍生坐标数据按 CC BY-SA 4.0 共享。

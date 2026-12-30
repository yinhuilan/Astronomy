# Codex 技能集

## 天文

[星空照片标注 · annotate-night-sky](./天文/annotate-night-sky/SKILL.md) 可以在你拍摄的星野、银河和堆栈照片上标注天体，生成中文高清 JPG 和可离线查看的互动 HTML。照片与星表在本地进行匹配。

> 请用 $annotate-night-sky 标出这张照片里的星云、星系和星座。把只能确定位置的暗弱目标单独放一层，另存高清图和互动星图。

| 图层 | 内容 |
| --- | --- |
| 星系与星云 | 中文名、目录编号、定位圈和引线 |
| 星座、亮星与星团 | 星座连线、名称与辨认提示 |
| 暗弱目标 | 虚线标示星表位置，互动版默认关闭 |

互动图支持点击定位、拖动、滚轮或双指缩放、开关图层和查看无标注底图。导出文件会内嵌 JPEG，分享前请检查照片中的位置等元数据。

### 安装

下载并解压仓库，或将仓库克隆到本地。在仓库根目录执行以下命令，适用于 macOS 或 Linux。若已经安装同名技能，命令会保留现有版本。

```sh
skills="${CODEX_HOME:-$HOME/.codex}/skills"
mkdir -p "$skills"
if [ ! -e "$skills/annotate-night-sky" ]; then
  cp -R "天文/annotate-night-sky" "$skills/"
fi
```

在新的 Codex 会话中附上照片，或提供本地照片路径，输入上面的示例请求。只需安装技能目录，星表已随附。

### 环境与适用范围

- 星点测量和投影使用 Python 3、NumPy、Pillow。互动图导出使用 Node.js。高清 JPG 还需要 Playwright 和 Chrome 或 Chromium。
- 内置脚本适合能辨认参考星的直线投影星空照片。需要先由 Codex 识别参考星，或利用已有的天球坐标解。鱼眼、拼接或过窄视场可能需要其他解算方式。
- 星座连线用于认星。定位圈不代表天体实际范围。仅凭星表坐标无法确认照片记录到了暗弱目标的细节。

参见[工作流程与参数示例](./天文/annotate-night-sky/references/workflow.md)和[星表来源及授权](./天文/annotate-night-sky/assets/SOURCES.md)。D3-Celestial 的许可声明随包附带。OpenNGC 星表及其衍生坐标数据按 CC BY-SA 4.0 共享。

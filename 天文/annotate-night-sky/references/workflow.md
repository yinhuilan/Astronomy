# 本地标注工作流

## 环境和底图

脚本使用 Python 3、NumPy、Pillow 做星点测量和坐标运算。输出 HTML 使用 Node.js，高清 JPG 还需 Playwright 与 Chromium 或 Chrome。当前 Mac 的常用路径如下，其他环境使用实际安装位置。脚本通过相对路径访问技能资源，安装到别处时修改 S。

```sh
S="${CODEX_HOME:-$HOME/.codex}/skills/annotate-night-sky"
R="$HOME/.cache/codex-runtimes/codex-primary-runtime/dependencies"
PY="$R/python/bin/python3"
export NODE_PATH="$R/node/node_modules${NODE_PATH:+:$NODE_PATH}"
"$PY" -c 'import numpy, PIL'
node -e 'require("playwright")'
```

在项目独立工作目录中操作。使用正确朝向、sRGB、未经二次裁切的高质量 JPEG 作为 photo.jpg。TIFF 可用 macOS 的 sips 从原片导出工作副本，例如下方命令。先确认输出路径未被占用。原片已经是正确朝向的 JPEG 可直接传入原路径。互动图会内嵌这份 JPEG，外发前留意其中可能含有相机、地理位置等元数据。

```sh
sips -s format jpeg -s formatOptions 97 "$SOURCE" --out photo.jpg
sips -Z 1440 photo.jpg --out view.jpg
sips -g pixelWidth -g pixelHeight view.jpg
```

## 为每张照片选择参考星

查看预览，找出特征星形。使用星座连线的拓扑、亮度次序、星间角距和邻近星座交叉验证。以下命令列出候选星座的连线顶点、最邻近 HIP、星等、赤经和赤纬，用实际候选星座缩写替换 Cas 和 Per。若顶点离最近恒星较远则不要拿来当参考星。

```sh
"$PY" -B - "$S" Cas Per <<'PY'
import sys, numpy as np
sys.path.insert(0,sys.argv[1]+'/scripts')
from solve import features,unit
s=features('stars.6')
u=unit([v['geometry']['coordinates'] for v in s])
for f in features('constellations.lines'):
    if f['id'] not in sys.argv[2:]: continue
    for track in f['geometry']['coordinates']:
        print(f['id'])
        for c in track:
            dot=u@unit(c)
            i=dot.argmax()
            if dot[i]>.9999999: print(s[i]['id'],s[i]['properties']['mag'],c)
PY
```

在 field.json 中填写预览的真实宽高 size、至少 6 颗不同参考星 anchors，优先 8–15 颗，尽量覆盖中心与四周。每行依次为 HIP 数字编号、x、y。以预览左上角为原点，向右向下为正。horizon 用从左至右的折线表示天空下界，x 从 0 严格递增至宽度。纯星空可省略，复杂树枝、倒影、地景空隙还需人工筛除。以下仅示范数据格式，严禁对新照片复用示例数值。

```json
{"size":[1080,1440],
 "anchors":[[11767,221,898],[24608,856,743],[5447,496,55],[746,237,425],[4427,329,473],[15863,675,522],[14576,754,393],[28360,898,854],[9640,598,279]],
 "horizon":[[0,1034],[150,1118],[434,1250],[530,1170],[650,1170],[805,1120],[915,1076],[1000,1030],[1080,940]]}
```

## 求解与核验

```sh
"$PY" "$S/scripts/solve.py" photo.jpg field.json solved.json
```

有与成片严格同坐标的实测星点表时，可在命令末尾追加 `--cat stars.cat`，空白分隔的数值列为全尺寸 x、y、可选通量，后续列忽略。无通量时按从亮到暗排序。默认从照片检测局部亮峰，大图可能用 JPEG 降采样解码测量，再换算回全尺寸坐标。脚本拒绝覆盖已有解。

内置算法以参考星拟合天球到图面的透视投影，用独立星表点与实测亮峰迭代匹配，逐步拟合二至四阶畸变。按 HIP 编号留出一部分非锚点星作核验。stats 中 matched 为最终拟合组匹配数，check 和 possible 是匹配核验星数及预计核验星数。median 和 p90 仅描述成功匹配的核验星在底图尺度上的像素偏差，不能代表所有位置的精度。checks 的 predicted 和 measured 坐标均按 size 表示。检查分布是否覆盖目标附近，尤其在边缘、强光、前景附近和少星区域，避免只看中位数。

参考星错误、天空过窄或畸变过大时，先改正参考星和遮罩再试。无法稳定通过核验时换可靠的局部解算方式，避免放宽阈值强行出图。若另有 WCS，可用与实际照片匹配的星表投影构造与下面渲染接口同结构的数据，核验数字必须来自实际测量。FITS 的像素起点和 y 轴可能与预览不同。

筛出初步候选，按目标名称或编号另查遗漏项。以照片实际信号决定是否标注。星表中的大小和目录星等无法单独判定可见性。

```sh
node - <<'JS'
const {groups,objects}=require('./solved.json')
console.log(Object.keys(groups))
for(const [id,v] of Object.entries(objects))
 if(v.M||v.name||+v.arcmin>=18||(v.cat==='s'&&v.mag<2.6)) console.log(id,v.xy,v.type,v.const,v.name,v.M)
JS
```

## 制作标签

在 labels.json 中手动排版，坐标和半径采用 field.json 的 size 单位。脚本只画明确选中的 items。以下片段与上面的示例配套。

```json
{"title":"冬季银河","subtitle":"NIGHT SKY","longEdge":5760,"legend":true,
 "items":[
  {"id":"Cas","at":[245,353],"title":"仙后座","note":"五颗亮星连成倾斜的 W 形。"},
  {"id":"NGC0224","title":"仙女座大星系","code":"M31","at":[298,109],"r":31,"note":"上方细长的弥散光斑。"},
  {"id":"IC1805","title":"心脏星云","code":"IC 1805","at":[425,644],"r":19},
  {"id":"NGC0869+NGC0884","title":"英仙座双星团","code":"NGC 869 + NGC 884","at":[475,445],"r":13},
  {"id":"HIP11767","title":"北极星","code":"Polaris","at":[282,901],"r":8},
  {"id":"NGC0221","title":"伴星系","code":"M32","at":[453,147],"r":3.2,"extra":true}
 ]}
```

- id 取自 solved.json。星座用 groups 中的缩写。at 是星座名中心基线位置，必要时覆盖繁体或不常用译名。lines 设置为 false 可只显示星座名。boundarySamples 仅为落在画内的星座边界采样点，不是中心，只有少许边界入镜的星座通常省略。
- 天体使用 objects 中的准确键，例如 NGC0224、IC0405、HIP11767。脚本自动查找圈心。加号仅用于一并标记的紧邻目标，圈心取两者平均。at 为文字靠近天体一侧的基线端点，r 为定位圈半径，沿引线留出空间。推荐给每个目标写一句有助辨认的 note。
- cat 默认由星表分类推断，必要时用 g 星系、n 星云、c 星团、s 亮星覆盖。extra 为 true 时只在互动版开启暗弱目标后显示。部分入镜在 code 或 note 中明确。星表中心在画外的目标需要单独核实，不能擅自把坐标挪到画内。
- 右下角没有空位时设 legend 为 false。默认静态图长边最多 5760 像素，不放大低分辨率原图。指定 outputs 为 ["jpg"] 或 ["html"] 可只导出一种。

## 导出

```sh
node "$S/scripts/render.cjs" photo.jpg solved.json labels.json "星图_v1"
sips -Z 1440 "星图_v1.jpg" --out "星图_v1_预览.jpg"
```

脚本校验照片内容摘要并使用新文件名。Chrome 位于其他路径时通过环境变量 CHROME_PATH 指定。检查预览、原尺寸局部和互动功能。输出 HTML 内嵌底图、SVG 与脚本，可离线使用。星表与授权见 [数据来源](../assets/SOURCES.md)。保留相关归属信息，交付单独 JPG 时在说明中附上来源。

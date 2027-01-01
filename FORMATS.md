# Link Cube 的文件格式与目录

> 已移除 `.lCube.xml` / `.lCube.unzipped.xml` 支持。下面第 4、5、7.2 节
> 仅作为旧格式的历史说明保留；当前只使用标准 `.xml`、`.unzipped.xml`
> 以及标准 XML 中的 `# ... #` 高级注释曲面切割。

Link Cube 现在把“源文件”和“展开文件”分开：

- **源文件**只写规则：轴、切割面、生成参数；
- **展开文件**写结果：每块的实际网格、颜色、侧别。

这样源文件很短、可读；展开文件加载快、可直接转。

---

## 1. 目录和定位

| 文件 | 目录 | 定位 |
| --- | --- | --- |
| `.xml` | `res://C/Program Files/` | 标准 pCubes 源文件，平面切割 |
| `.unzipped.xml` | `res://C/User/Administrator/AppData/Local/Puzzles/` | 标准 XML 的展开结果 |
| `.lCube.xml` | `res://C/Program Files/` | Link Cube 原生源文件，轴 + 曲面 |
| `.lCube.unzipped.xml` | `res://C/User/Administrator/AppData/Local/Puzzles/` | 原生曲面 XML 的展开结果 |
| `.Lcub` | 展开文件旁边 | 纯内部加速缓存，不是用户格式 |
| 外部交换目录 | `res://C/User/Administrator/Downloads/` | 移动端文件管理器唯一可见的目录；默认导入/导出位置 |

移动端路径规则：

- `res://C/` 是应用内部，文件管理器看不到；
- `res://C/User/Administrator/Downloads/` 和外界互通，放 `.lCube.xml` 或 `.unzipped.xml` 到这里；
- 通用导入、导出 XML 的对话框默认打开这个 Downloads 目录；
- 从 Downloads 导入的源文件，其展开文件写回 Downloads 同目录，不写内部 `Puzzles/`。

加载器扫描两个目录：

- `Program Files`：`*.xml`、`*.lCube.xml`；
- `Puzzles`：`*.unzipped.xml`、`*.lCube.unzipped.xml`。

---

## 2. 源文件和展开文件的对应

同名 stem 匹配：

```text
Curvy Copter.lCube.xml
  -> Curvy Copter.lCube.unzipped.xml

Helicopter.xml
  -> Helicopter.unzipped.xml
```

加载规则：

1. 先找源文件；
2. 找同名展开文件；
3. 展开文件比源文件新 → 直接加载展开文件；
4. 源文件比展开文件新：
   - 标准 `.xml`：应用内重新展开，写新的 `.unzipped.xml`；
   - 曲面 `.lCube.xml`：需要用**通用导入**现场生成新的 `.lCube.unzipped.xml`。

`OrderCache.txt` 可以写源文件名，也可以写展开文件名；列表按源文件显示，不会重复显示源和展开两份。

---

## 3. `.xml`：标准 pCubes 源文件

根节点还是 pCubes `Data_Version = "2"`：

```xml
<?xml version = "1.0" encoding = "UTF-8"?>
<xml Data_Version = "2" >
    <Interface>
        <Name>Helicopter cube</Name>
        <Inventor>Adam G. Cowan</Inventor>
    </Interface>
    <Script>
        W := 0.5;
        D := W / sqrt(2);
    </Script>
    <Axes TurningAngles = "Pi" JumbleAngle = "Arccos(1/3)"
          PlaneDistances = "-D; D" FixedLayers = "1" >
        <Axis NormVector = "0; 1; 1" />
    </Axes>
    <Figure>
        <LoadFrom File = "Figures\Cube.xml" />
        <SplitByAxes/>
        <RemoveGrayParts/>
    </Figure>
</xml>
```

- 只支持平面切割；
- 可以直接放进 pCubes 的 `Puzzles/`；
- 展开后是 `.unzipped.xml`：把每一块写成独立的 `<Part>`，不再有 `<SplitByAxes/>`；
- `<LoadFrom File="...">` 从外部几何文件加载 `<Figure><Part>`，路径相对 `res://C/Program Files/` 或 `res://C/Program Files/Figures/`；
- 外部几何文件共享源文件的 `<Script>` 变量(如 `W`)；
- `<RemoveGrayParts/>` 会移除所有面都是灰色/无色的内部 Part；
- 3x3x3 的几何体文件是 `C/Program Files/Figures/Cube.xml`。

`<Turn>` 是 Figure 的几何构造操作：

```xml
<Turn Axis="0" Layer="1" Angle="Pi/2"/>
<SplitByAxes/>
<Turn Axis="0" Layer="1" Angle="-Pi/2"/>
```

- `Axis` 是 `<Axes>` 中 `<Axis>` 的 0 基索引；
- `Layer` 是层号，**0 = 第 1 层，1 = 第 2 层，2 = 第 3 层**，依此类推；
- 先转动指定层，再用 `<SplitByAxes/>` 切出新面，最后反向转回；
- `Kubik Konfusion.xml` 就是用它构造边转切割的示例。

`<Cylinder>` 用来添加圆柱几何体：

```xml
<Cylinder Radius="RC" Color="FFFF00">
    <Base X="W" Y="0" Z="0"/>
    <Top X="W * 0.01" Y="0" Z="0" Color="FFFF00"/>
</Cylinder>
```

- `Radius` 是圆柱半径；
- `Color` 是圆柱侧面的颜色；
- `<Base>` 是圆柱起点；
- `<Top>` 是圆柱终点；
- `<Top Color="...">` 是顶面颜色；
- 圆柱会被正常的 `<SplitByAxes/>` 切分，并参与后续 `<Turn>` 构造；
- 圆柱块和普通块使用同一套层识别；
- 带圆柱/圆盘的曲面谜题和 lCube 使用宽松层处理：允许曲面块跨平面继续转层；
- 标准多面体谜题按实际切割面是否对齐来判定层能不能转；
  Narcissus 初始 4 个转角轴可转，类转面轴被锁定，转角后切割面转正，相关类转面轴自然解锁；
- 归层时用块在轴上的投影区间与切割平面之间的层区间做重叠判断，
  取覆盖块长度最多的那一层，不使用质心；
- 可以直接拖动圆柱顶面来转动它所在的层。

`<Circle>` 是带极小厚度的圆盘：

```xml
<Circle Radius="R" Color="clRed" Center="-WC; 0; 0" />
```

- 圆盘法线沿原点到 `Center` 的方向；
- 没有 `Top`，厚度固定为 `0.0002`(极小厚度，不是绝对 0)；
- 颜色支持 `Colors.xml` 里的代号，如 `clRed`、`clOrange`；
- 圆盘块和普通块一样参与所有轴的切割与层判断；
- 其它轴转层时，圆盘位于该层内的部分会被切下并跟着转；
- `<Connect>` 继续决定同一轴哪些层一起动，因此不同轴的绑定会产生不同结果。

颜色代号从：

```text
C/Program Files/Figures/Colors.xml
```

读取，格式是：

```text
clRed = "ff0000";
```

`<Connect>` 把同一轴上的多个层绑定在一起：

```xml
<Connect Axis="0" Layers="0;2;4"/>
```

- `Axis` 是轴编号，从 0 开始；
- `Layers` 是层编号，从 0 开始；
- 转动其中任意一层时，这些层一起转；
- 未列出的层仍独立旋转。

外部几何文件 `Figures/Cuboid.xml` 支持：

```xml
<LoadFrom File="Figures\Cuboid.xml" />
```

并可使用 `WX/WY/WZ` 和 `DWX/DWY/DWZ` 参数。`DWX/DWY/DWZ`
不写时默认为 `0`。

`<Axis BaseVector="x; y; z">` 指定转动轴的起点，用于多核心魔方：

```xml
<Axis NormVector="1; 1; 1" BaseVector="0; 0; Ax" />
```

旋转轴经过 `BaseVector`，而不是原点。

`<Split Axis="0" From="1"/>` 用单个轴平面切割当前所有块：

```xml
<Split Axis="0" From="1"/>
```

- `Axis` 是轴编号；
- `From` 指定切割平面位置，对应 `PlaneDistances` 的第 `From` 个平面；
- 切割产生的新面不带颜色；
- 与 `SplitByAxes` 不同，它只切一个平面。

如果 `<Axes AvailableAngles="...">` 给了角度列表，转动只会吸附到这些角度；
没有写 `AvailableAngles` 时，按 `TurningAngles` 的倍数生成允许角度。
不会吸附到一个 Axis 中不存在的角度。

### 高级注释：圆锥 / 球形切割

标准 XML 的 `<Axes>` 或 `<Axis>` 标签行可以在 `# ... #` 注释里写
当前切割面的类型。pCubes 会忽略这些注释，Link Cube 会读取：

```xml
<Axes TurningAngles="Pi" PlaneDistances="-D; D" FixedLayers="1"
      > #Type = "Cone" SlopeAngle = "Pi / 4" Side = "1"#
```

球形切割：

```xml
<Axes TurningAngles="Pi" PlaneDistances="-D; D" FixedLayers="1"
      > #Type = "Sphere" Radius = "W" Side = "1"#
```

- `Type`：默认 `Plane`；`Cone` 为圆锥切割面，`Sphere` 为球形切割面；
- `Slope`：圆锥母线与高的夹角(弧度)；
- `Radius`：球形切割面的半径；
- `Side`：默认 `1`，可选 `-1`；
- 圆锥的高 / 球心与最近点的连线沿 `BaseVector + NormVector` 的直线；
- 圆锥顶点 / 球形切割面距原点最近的点由 `PlaneDistances` 决定；
- `PlaneDistances` 为负数的球/锥保留在其负侧，使同轴两层各自对应自己的球冠/锥冠；不能把它镜像到正侧，否则两层会落在同一个曲面上，其中一层会变成另一层的补集；
- 球形切割面距原点的最近点、球心都在同一条轴上，球心从最近点沿轴向向外偏移 `Radius`；
- 球形面内部为负侧；注释 `Side="1"` 选择球内侧的球冠层，`Side="-1"` 选择外侧(球面的正负号与圆锥相反，解析时已转换)；
- 单个圆锥/球形曲面只能表示外侧的锥冠/球冠层；有限区间中间层会被视为固定层跳过(不必依赖 FixedLayers)，否则需要两个曲面才能围成中间层；
- 带圆锥/球形注释的标准源是 `source_only`，修改源文件后需点击“刷新模型”重新生成展开文件；
- 圆锥和球形切割面使用 CSG 切割方式生成；结果保存在展开文件和 `.Lcub` 中；
- `<Figure>` 中的 `SplitByAxes`、单个平面 `Split Axis ... From ...`、`Turn`、`Undo` 现在也适用于圆锥/球形曲面：Turn 按曲面所在层选择块，Split 用同一个曲面继续切分，Undo 只撤销旋转不撤销切面；
- 在 `<Figure>` 内可写 `#Subtract SphereRadius = "R" /#` 高级注释，从当前所有块中减去以原点为球心、半径 `SphereRadius` 的球体；该操作在构造操作之后执行；
- `PlaneDistances` 里相同的值不再去重，例如 `-0; 0` 用于表达两侧切割面。

标准多面体在层切割面没有对齐时锁定该轴，不会在转动时动态生成新的切割线。
只有当下面的块完整落在层内(或转动后切割面重新对齐)时才允许转层。

`<Undo Repeat="24"/>` 撤销最后 24 次构造 Turn：

```xml
<Undo Repeat="24"/>
```

- `Repeat` 不写时默认为 `1`；
- 只撤销 Turn 造成的旋转；
- 之前 Split 产生的切割面保留，不会合并回去。

`<Axes TurnAxesWithLayer="0">` 表示这个轴系绑定到第 0 层：

- 层号同样是 0 基，`0` 是第 1 层，`1` 是第 2 层；
- 当绑定层被转动时，整个 `<Axes>` 轴系跟着一起旋转；
- 之后选择别的轴时，使用的是旋转后的轴方向；
- `Little Chop (24-Cube).xml` 的 `TurnAxesWithLayer="0"` 就是这种情况。

标准 `.xml` 的展开完全在应用内完成：用 `PuzzleEngine` 现有的平面切割器切块，然后写 `Puzzles/<stem>.unzipped.xml`。不需要网络。

---

## 4. `.lCube.xml`：Link Cube 原生源文件

源文件只写轴、曲面和生成参数，**不写 `<Pieces>`**：

```xml
<?xml version="1.0" encoding="UTF-8"?>
<lCube version="1">
    <Interface>
        <Name>Curvy Copter</Name>
        <Menu>Other cubes\Edge Turning\Curvy Copter</Menu>
        <Inventor>Tom van der Zanden</Inventor>
        <Body Color="808080" />
    </Interface>
    <Script>
        W := 0.5;
        D := 0.353666667;
        Apex := 0.166666667;
        Slope := 1.890053894;
    </Script>
    <Axes TurningAngles="Pi" JumbleAngle="Arccos(1/3)">
        <Axis Type="CurvedCone"
              NormVector="0; 0.707106781; 0.707106781"
              Depth="0.353666667" Apex="0.166666667"
              Slope="1.890053894" Branch="1" Side="1" />
        ...
    </Axes>
    <Generate Shape="Cube" Size="1" Resolution="96" Gap="0.004" />
</lCube>
```

### 4.1 Axes

- `TurningAngles`：基本转角，弧度；Curvy Copter 是 `Pi`；
- `JumbleAngle`：Jumble 角，弧度；Curvy Copter 是 `Arccos(1/3)`；
- 每个 `<Axis>` 同时描述转轴和切割面：
  - `Type`：切割类型，和旧 `<CurvedCuts>` 标签同名：`Plane`、`CurvedCone`、`Sphere`、`Cylinder`、`Cone`、`Bump`、`Saddle`；
  - `NormVector`：转轴方向，也是切割面轴向；
  - 其余属性是该类型自己的参数；
  - `Side`：`1` 取曲面正侧，`-1` 取负侧。

可以写多个 `<Axes>`，每组有自己的 `TurningAngles` / `JumbleAngle`：

```xml
<Axes TurningAngles="Pi">
    <Axis Type="CurvedCone" NormVector="0; 1; 1" Depth="0.35" Apex="0.16"
          Slope="1.89" Branch="1" Side="1" />
</Axes>
<Axes TurningAngles="Pi / 2">
    <Axis Type="Plane" NormVector="0; 0; 1" Distance="0.0" Side="1" />
</Axes>
```

应用现在会按**每根轴**保存自己的转角，不再只取第一组。导出时也会按转角重新分组成多个 `<Axes>`。

旧写法仍然兼容：`<Axis Surface="...">` 配合单独的 `<CurvedCuts>` 仍然可以解析；新导出一律写合并写法。

注意：平面是**半空间**切割。半空间在绕法线转 90° 后通常不会回到自身，所以 90° 的面转不能只靠一个 `<Plane>` 半空间表示；需要两层平行平面组成 slab。多个 `<Axes>` 解决的是“每根轴可以有不同转角”，不改变这一点。

### 4.2 CurvedCone

当前 Curvy Copter 的 12 个切割面是圆锥，写法：

```xml
<Axis Type="CurvedCone"
      NormVector="0; 0.707106781; 0.707106781"
      Depth="0.353666667" Apex="0.166666667"
      Slope="1.890053894" Branch="1" Side="1" />
```

隐式场：

```text
z = NormVector · p
r = sqrt(|p|² - z²)

cap     = z - max(0, Apex)
lateral = (Slope * (z - Apex) - r) / sqrt(1 + Slope²)

f(p) = min(cap, lateral)
```

- `f > 0`：圆锥内部；
- `f < 0`：圆锥外部；
- `f = 0`：圆锥面。

参数：

| 字段 | 含义 |
| --- | --- |
| `Type` | 固定为 `CurvedCone` |
| `NormVector` | 圆锥轴向 |
| `Depth` | Fcubes 参考深度，`212.2 / 300 / 2 = 0.353666667` |
| `Apex` | 圆锥顶点，`100 / 300 / 2 = 0.166666667` |
| `Slope` | `sqrt(1 - Depth²) / |Depth - Apex| ≈ 1.890053894` |
| `Branch` | `1` 为轴向正方向的半圆锥 |

### 4.2.1 Plane：直线切割

平面也是 `<Axis>`，`Type="Plane"`：

```xml
<Axes TurningAngles="Pi" JumbleAngle="0">
    <Axis Type="Plane" NormVector="0; 0; 1" Distance="0.25" Side="1" />
    <Axis Type="CurvedCone"
          NormVector="0; 0.707106781; 0.707106781"
          Depth="0.353666667" Apex="0.166666667"
          Slope="1.890053894" Branch="1" Side="1" />
</Axes>
```

- `NormVector` 是平面法线；
- `Distance` 是沿法线的距离；
- 隐式值 `n·x - d`，`Side="1"` 取正侧；
- 内置 CSG 用平面 cutter 切分，`Sides` 会多一个分量；
- 混合平面 + 圆锥已经测试过：2 个曲面得到 4 个块。

不再需要单独维护 `Surface` 下标；`Type` 直接写在对应轴上。  
如果旧文件仍用 `<Axis Surface="...">` + `<CurvedCuts>`，应用会兼容；插入新曲面导致下标错位时，应用也会按轴方向尝试自动纠正。

注意：当前 `<Axes>` 的 `TurningAngles` / `JumbleAngle` 是整组共享的。  
如果直线切割需要和曲面轴不同的转角(例如 90° 面转)，目前还不支持逐轴角度；需要扩展 `<Axis>` 上的每轴转角。

### 4.3 Figure：几何外形

`<Figure>` 描述魔方的外部实体，和标准 XML 的 `<Figure>` 同构：

```xml
<Figure>
    <Part>
        <Vertices>
            <Add Vector="-W; -W; -W"/>
            ...
        </Vertices>
        <Faces>
            <Face Color="C80000" VertexIndexes="0; 1; 3; 2"/>
            ...
        </Faces>
    </Part>
    <Name>Cube</Name>
</Figure>
```

- `<Part>` 的顶点/面就是基体几何；
- `W` 来自 `<Script>`，当前 `W := 0.5`；
- `Face Color` 定义外表面颜色；
- `<Name>` 是外形名称(如 `Cube`)；
- 生成器会把 `<Part>` 三角化后作为基体实体，再用 `<CurvedCuts>` 切分；
- 如果没有 `<Figure>`，才退回 `<Generate Shape="Cube" Size="1">` 的立方体。

### 4.4 Generate

```xml
<Generate Shape="Cube" Size="1" Resolution="96" Gap="0.004" />
```

- `Shape="Cube"`：基体是立方体；
- `Size="1"`：边长 1，坐标范围 `[-0.5, 0.5]`；
- `Resolution`：导入/生成的精度。
  - 内置 CSG 用它设置符号采样和圆锥圆周分段数；
  - 桌面使用源文件原值，移动端上限 48；
  - 值越高，曲面越细、三角面越多、生成越慢；
- `Gap`：每块向内腐蚀的缝隙宽度。

---

## 5. `.lCube.unzipped.xml`：原生展开文件

展开文件在源文件基础上增加 `<Pieces>`：

```xml
<Pieces>
    <Piece Sides="1; -1; -1; ...">
        <Vertices>
            <Add Vector="..."/>
        </Vertices>
        <Faces>
            <Face Color="C80000" VertexIndexes="0; 1; 2"/>
            <Face Color="-1" VertexIndexes="1; 2; 3"/>
        </Faces>
    </Piece>
    ...
</Pieces>
```

- 每块是独立刚体；
- `Sides`：每块对每个轴的预计算侧别，`+1 / -1 / 0`，长度等于轴数；
- `Color="-1"`：使用 `<Body Color>` 的内部颜色；
- 外表面颜色来自六面调色板；
- 当前 Curvy Copter 是 **45 块**。

`Sides` 可以省略；省略时应用在加载时计算，但会慢一些。生成器默认写入。

---

## 6. 为什么展开文件里要写每块

`<Axes>` 和 `<CurvedCuts>` 是切割规则，不是最终网格。应用要转的是刚体块，需要：

- 每块顶点/三角形；
- 每块外表面颜色；
- 内部 body color；
- 每块对 12 个曲面的侧别；
- 切割面的三角化结果、缝隙。

所以 `.lCube.xml` 是配方，`.lCube.unzipped.xml` 是烘焙结果。  
标准 `.xml` 的平面切割很便宜；曲面 `.lCube.xml` 用应用内置 CSG 现场展开。

---

## 7. 离线生成

### 7.1 标准 `.xml`

点击 **刷新模型** 时自动完成：

1. 扫描 `Program Files/` 下的 `.xml` 源；
2. `PuzzleEngine` 按轴平面切块；
3. 写 `Puzzles/<stem>.unzipped.xml`；
4. 重新加载列表，优先使用展开文件。

源文件比展开文件新，或展开文件缺失时才会重新生成。完全离线，不需要外部程序。

### 7.2 曲面 `.lCube.xml`

点击 **刷新模型** 时同样自动完成：

1. 扫描 `Program Files/` 下的 `.lCube.xml` 源；
2. 用内置 CSG 做三角面切割；
3. 写 `Puzzles/<stem>.lCube.unzipped.xml`；
4. 重新加载列表。

- 没有展开文件的源文件不再需要“普通导入”；
- 已有且比源文件新的展开文件会直接复用；
- 不调用 `.exe` / Python / 外部生成器。

当前仓库里已经生成好：

- 源文件：`C/Program Files/Curvy Copter.lCube.xml`；
- 展开文件：`C/User/Administrator/AppData/Local/Puzzles/Curvy Copter.lCube.unzipped.xml`；
- 缓存：同目录 `.Lcub`。

---

### 7.3 通用导入(内置 CSG 三角面切割)

谜题面板里的 **通用导入** 统一使用内置 CSG：

- [csg_cutter.gd](scripts/csg_cutter.gd)；
- 每个符号单元由 `CSGCombiner3D` + 圆锥/平面/球体 cutter 布尔切割；
- 输出真正的三角面块，不是方块体素；
- jumble 恢复，`JumbleAngle` 不再清零；
- `<Generate Resolution>` 控制采样和圆锥段数：桌面原值，移动端最多 48；
- 生成在主线程逐块 `await`，HUD 显示进度，界面保持可响应；
- 切缝是在外表面与切面相交处生成的黑色线段；
- `Gap` 会做很小的逐块收缩，避免共面闪烁；
- **选层恢复为原来的精确判定**，不用质心近似；
- 生成完成后会写出 `.lCube.unzipped.xml`；之后加载或再次导入都走普通展开文件的显式块路径；
- 转动动画最后一帧先提交变换并绘制，下一帧再刷新对齐/颜色/HUD，避免“停一下才归位”。

桌面和手机走同一套内置 CSG；项目不再包含或调用任何外部 `.exe` / Python。

通用导入只读源文件，不写 `res://`。

---



---

## 9. 导出规则

导出对话框会根据当前魔方类型给两个选项：

| 导出后缀 | 内容 |
| --- | --- |
| `.lCube.xml` | **源文件**：Interface + Script + Axes + CurvedCuts + Generate，**不含 `<Pieces>`** |
| `.lCube.unzipped.xml` | **展开文件**：包含 45 个 `<Piece>` 和 `Sides` |

标准魔方同理：

| 导出后缀 | 内容 |
| --- | --- |
| `.xml` | 源文件，保留 `<SplitByAxes/>` |
| `.unzipped.xml` | 展开文件，每块一个 `<Part>`，无 `<SplitByAxes/>` |

如果当前加载的是展开文件，直接导出 `.lCube.xml` 会得到源文件；导出 `.lCube.unzipped.xml` 才会得到完整块网格。

标准 `.unzipped.xml` 导出会按 pCubes 的习惯写：

- 内部面不写 `Color`，而不是 `Color="-1"`；
- 顶点写数值，不写 `W * ...` 表达式；
- 每个面的索引调整为从外部看逆时针，避免 pCubes 背面剔除后露出灰色内部面；
- 不再自动补 `FixedLayers = "1"`；
- 当前文件是展开文件时，默认导出后缀为 `.unzipped.xml`；源文件默认 `.xml`；
- 当前 Link Cube 文件是展开文件时，默认后缀为 `.lCube.unzipped.xml`。

---

## 10. 性能

- `.lCube.unzipped.xml` 解析后写 `.Lcub`；启动先查缓存，缓存有效就不再读大 XML；
- 45 块共享一个材质；
- 曲面块直接使用 `MeshInstance3D`，不再多包一层 `Node3D`；
- unshaded 曲面块不生成法线；
- 曲面块关闭阴影投射；
- 每块 `Sides` 预计算，引擎按块缓存；只有被转动的块重新计算；
- 每块 `ArrayMesh` 缓存在 def 上。

实测(缓存已生成)：

| 操作 | 优化前 | 优化后 |
| --- | --- | --- |
| 切到 Curvy Copter | ~424 ms | ~82 ms |
| 重新构建同一魔方 | ~370 ms | ~19 ms |
| 刷新选择/12 轴对齐 | ~351 ms | ~2–4 ms |

当前场景约 123 draw calls、20,320 primitives、297 objects，45 个块；GPU 不是瓶颈。

---

## 11. 显卡与渲染兼容

固定使用 **Compatibility / OpenGL 3**：

```ini
[rendering]

; 固定使用 Compatibility / OpenGL 3。
renderer/rendering_method="gl_compatibility"
renderer/rendering_method.mobile="gl_compatibility"
textures/vram_compression/import_etc2_astc=true
```

Windows 启动日志：

```text
OpenGL API 3.3.0 ... Compatibility - Using Device: ...
```

注意：

- OpenHarmony 的 Godot 端口目前不提供 `gl_compatibility` 的 RenderingDevice，会报：

```text
Failed to create opengl3 context
Cannot instantiate RenderingDevice-based renderer with renderer type 'gl_compatibility'
```

这是该移植版/系统驱动的问题，需要在 OpenHarmony Godot 端口侧解决；项目本身仍保持桌面/常规 Android 的 OpenGL 设置。

`project.godot` 的注释必须用 `;`，不能用 `#`；`#` 会被当成配置键的一部分，导致 `renderer/rendering_method` 实际没有生效。

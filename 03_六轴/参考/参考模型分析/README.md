# 参考模型只读分析

任务依据：`03_六轴\参考\BRIEF_reference_review.json`（2026-10-29）。只分析 robotopia 与 Vika-350（R-350）两个关节臂；悬臂机械手是直角坐标式，按简报不分析、不解压。

**先看**：`对比表.md` → 两份结构摘要 → 截图。

| 路径 | 内容 |
|---|---|
| `对比表.md` | 两个模型的尺度、外观、传动、宏复现难度、仿真影响对比 |
| `robotopia/结构摘要_robotopia.md` | 关节、偏置、尺度、驱动方式 |
| `robotopia/*.png` | 等轴测、前视、右视、俯视 + 沿 J2 轴侧视 |
| `R350/结构摘要_R-350.md` | 同上，另含内部传动链 |
| `R350/*.png` | 四个标准视图 + 侧视 + 隐藏外壳内部图 2 张 + 剖视尝试 3 张 |
| `*/<模型>_open_report.txt`、`_dependencies.txt`、`_components.csv`、`_mates.txt`、`_geometry.txt` | 打开结果、依赖、组件位置与包围盒、顶层配合、轴线几何计算 |
| `R350/R350_axes.csv` | R-350 轴承、齿轮、电机的最大圆柱面轴线（装配坐标） |
| `ref_hash_before.csv`、`ref_hash_after.csv` | 两个参考文件夹全部 182 个文件的 SHA-256；前后完全一致 |
| `tools/` | `ref_inspect.cs`（SolidWorks API，只读打开/导出/隐藏/剖切/关闭）、`run_inspect.ps1`（入口，Windows PowerShell 5.1）、`axis_geometry.ps1` 与 `joints_*.csv`（关节轴线及来源，几何计算） |
| `LOG.md` | 每条命令及其结果，含失败记录 |

## 只读保证

- `OpenDoc6` 使用 Silent | ReadOnly；图片用 `SaveAs3(..., Silent|Copy)` 导出到本目录。
- 隐藏组件、剖切、解析轻化件只在内存中进行，关闭时 `CloseDoc` 丢弃，不保存。
- 前后哈希比较：182 个文件路径、大小、修改时间、SHA-256 全部相同，参考文件夹中也没有新增文件。
- 未复制、另存或插入任何参考零件。

## 复现命令（在仓库根目录）

```bash
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "03_六轴/参考/参考模型分析/tools/run_inspect.ps1" -Mode open -Model robotopia
```

其余模式：`hash`、`deps`、`views`、`hide`、`show`、`section`、`unsection`、`axes`、`close`，参数格式见 `LOG.md` 中的实际调用。几何计算：`axis_geometry.ps1 -Model robotopia -GroundY -8.778` / `-Model R350 -GroundY 0`。

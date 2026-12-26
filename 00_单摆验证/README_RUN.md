# 单连杆与单摆：运行说明

全部文件保存在本文件夹。未安装软件、未修改系统设置、未使用 Multibody Link 插件。

## 文件

- `LinkBuilder.bas`：SolidWorks VBA 源码，可导入 VBA 编辑器。
- `LinkBuilder.swb`：与 BAS 相同的旧格式文本宏；已由外部 `RunMacro2` 实际执行。
- `run_sw.ps1` / `sw_automation.cs`：使用安装附带的强类型 Interop 接口调用宏和只读核验零件。普通 PowerShell COM 访问报 `0x8002802B`，该接口已绕过此问题。
- `link.SLDPRT` / `link.STEP`：实际生成的原生零件与 STEP。
- `sw_massprops.txt`：真实 API 读取的质量、质心和完整 3×3 惯量数组，注明 SI 单位和坐标系。
- `check_analytic.m` / `analytic_comparison.txt`：减去两个孔的几何解析推导及 API 相对误差。
- `build_pendulum.m` / `pendulum.slx`：脚本生成的 Simscape Multibody 模型。
- `angle.png` / `results.txt` / `simulation_data.mat`：真实仿真的角度曲线、数值结论与原始采样/零交叉数据。
- `sw_geometry_verify.txt`：保存的原生零件读回核验记录。
- `LOG.md` 与 `sw_*run*.txt`、`matlab_run*.txt`：命令、修改、失败原因和运行输出。保留了失败记录以便追溯。

## 坐标和解析约定

零件外边界：X = −20…220 mm，Y = −15…15 mm，Z = −5…5 mm。
孔1中心是原点；孔2中心为 (200,0,0) mm；两个通孔直径均为8 mm，孔轴沿 Z。
材料从本机中文材料库搜索，实际材料名及密度通过 API 再读回核验。

矩形体减去两个圆柱孔，质心为 (0.1,0,0) m。质心惯量采用与零件 XYZ 平行的坐标轴，孔1轴惯量为 `Icom_Z + m*0.1^2`。
对理论为零的质心 Y/Z，列绝对误差；零分母不计算百分比。质心总体误差采用向量范数。

模型先绕世界 Z 旋转 −90°，使连杆 +X 在关节 q=0 时竖直朝下；再连接转轴为 Z 的 Revolute Joint 与 File Solid 的原始参考帧。世界重力为 `[0 -9.81 0] m/s²`，因此与转轴垂直。
关节设置初始位置5°、初始速度0，均为高优先级目标；自由摆动，无驱动力矩、弹簧或阻尼。
File Solid 从 STEP 导入、从文件读取长度单位，以密度2700计算几何惯量；内部枚举是 `BasedOnType='Density'`。
变步长 `ode15s`、相对容差1e-9、绝对容差1e-11、最大步长0.001s，仿真10s。
周期取同向下降零交叉的相邻时间差均值，交叉时刻线性插值；额外与独立非线性复摆 ODE 比较整条角度曲线。
5°属于小角度近似，真实周期略长于线性公式；结果另列椭圆积分有限振幅理论以解释差异。
补充整曲线核对采用初始振幅的1%作为阈值（0.05°），误差实值同时保留。早期调试曾额外设为1e−5 rad，首次仿真未达到该额外严格阈值；用户要求的周期误差小于1%已达到。有限振幅理论与 STEP 几何仿真之间的微小残差也保留在结果中，没有用理论曲线替换仿真曲线。

## 重新运行

下面命令会重新生成对应的同名输出文件。保留个人修改前请先自行复制需要保留的版本。

```powershell
Set-Location -LiteralPath 'C:\Users\HJK\Desktop\项目\机械手臂\00_单摆验证'
powershell -NoProfile -ExecutionPolicy Bypass -File .\run_sw.ps1 -Mode macro
powershell -NoProfile -ExecutionPolicy Bypass -File .\run_sw.ps1 -Mode verify
& 'C:\MATLAB\MATLAB2024b\bin\matlab.exe' -batch build_pendulum -logfile matlab_rerun.txt
```

`-ExecutionPolicy Bypass` 仅用于这个 PowerShell 子进程，不更改持久执行策略。
如果只想再次运行已生成的模型，在本文件夹打开 `pendulum.slx` 后点击运行；结果计算及图片导出由 `build_pendulum` 完成。

若日后外部调用不可用，可在 SolidWorks 选择“工具→宏→运行”，打开 `LinkBuilder.swb`。
要使用 `.bas`：选择“工具→宏→新建”，在当前文件夹保存为 `.swp`；在 VBA 编辑器中“文件→导入文件”选择 `LinkBuilder.bas`，删除新建宏中空白的 `main` 以避免同名过程，再运行导入模块的 `main`。
本次外部执行已成功，不需要这一步手工回退。

## API 参考

- [SolidWorks RunMacro2](https://help.solidworks.com/2021/english/api/sldworksapi/SolidWorks.Interop.sldworks~SolidWorks.Interop.sldworks.ISldWorks~RunMacro2.html)
- [SolidWorks IMassProperty.GetMomentOfInertia](https://help.solidworks.com/2025/English/api/sldworksapi/SolidWorks.Interop.sldworks~SolidWorks.Interop.sldworks.IMassProperty~GetMomentOfInertia.html?format=P&value=)
- [MathWorks File Solid](https://www.mathworks.com/help/sm/ref/filesolid.html)
- [MathWorks 惯量参考系说明](https://www.mathworks.com/help/sm/ug/specify-custom-inertia.html)

具体枚举及方法签名同时以本机 SolidWorks 2025 Interop 和 MATLAB R2024b 库的实际读取为依据。

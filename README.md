# Coordinate-based Functional Connectivity Network Mapping（坐标 - 功能连接网络映射）

基于 **SPM12 + DPABI/DPARSF** 的功能连接网络映射（FCNM, Functional Connectivity Network Mapping）分析流程。

将 meta 分析纳入文献的脑坐标转化为 ROI 小球，按研究合并为种子 mask，在健康被试的静息态 fMRI 数据上计算种子点功能连接（zFC），再通过单样本 t 检验生成每篇研究对应的"共变网络"图谱。

## 目录结构

| 文件 | 说明 |
| --- | --- |
| `Coordinate_network_mapping_main_codes.m` | 主流程脚本（第 1~5 步，见下文"使用步骤"） |
| `ROI_ball_gen.m` | 根据坐标生成二值小球 ROI mask 的函数 |
| `BrainMask_mm.nii` | 参考图像：定义分辨率与统计掩膜（生成小球和单样本 t 检验时使用） |
| `BNA_MPM_thr25_1.25mm.nii` | Brainnetome Atlas 概率图谱（阈值 0.25，1.25 mm） |
| `BNA_mask_3m.nii` | Brainnetome Atlas 3 mm 掩膜 |

## 环境依赖

- MATLAB（建议 R2018b 及以上，需含 `xlswrite`/`xlsread` 支持）
- [SPM12](https://www.fil.ion.ucl.ac.uk/spm/)
- [DPABI / DPARSF](http://rfmri.org/dpabi)（批量计算功能连接）

## 使用步骤

对应主脚本中的五个部分：

### 第 1 步：添加路径
将 **SPM12**、**DPABI** 和本目录（含 `ROI_ball_gen.m`）加入 MATLAB 路径，清除环境变量。

### 第 2 步：准备纳入文献
- 下载所有纳入研究的 PDF，命名规则：`P + 编号 + 作者 + 发表年份`，例如第一篇为 `P01Li2017.pdf`；
- 放入主文件夹下自动创建的 `Articles_Included` 文件夹；
- 缺失的文献可随意创建一个占位 PDF（此处只读取文献名信息）。

### 第 3 步：填写坐标表
脚本会为每篇文献在 `Articles_Included_Excel` 下自动生成同名 `.xlsx` 表格，手动将各研究的 ROI 坐标填入 **D 列**（一行一个 ROI；多个 ROI 时下拉自动填充行名）。

### 第 4 步：生成 ROI 小球并合并
- 按坐标为每篇研究生成半径 4 mm 的小球 mask（参考 `BrainMask_mm.nii` 的分辨率）；
- 用 SPM `imcalc` 将同一研究的所有 ROI 小球合并为 `*_Seeds.nii`；
- 更换小球半径时，请同步修改脚本中对应的半径数值及输出文件夹名（如 `4mm_Seeds_Excel`）。

### 第 5 步：计算功能连接并统计
- 先在 DPABI 图形界面中设置好参数并保存为 `dpabi.mat`，脚本会加载该参数批量调用 `DPARSFA_run` 计算每个种子 mask 的 zFC；
- 随后用 SPM 批处理对每篇研究的 zFC 图做**单样本 t 检验**（`onesample`，掩膜为 `BrainMask_mm.nii`），得到 `spmT` 统计图。

## 运行前需要修改的路径

脚本中以下路径为原作者本机路径，运行前请按自己的目录修改：

| 位置 | 变量 / 内容 | 说明 |
| --- | --- | --- |
| 第 2 步 | `path` | 项目主文件夹路径（如 `D:\FCNM`） |
| 第 4 步 | `Reference_image_path` | 存放 `BrainMask_mm.nii` 等参考图像的路径 |
| 第 5 步 | `working_directory` | 所有被试数据的总文件夹位置 |
| 第 5 步 | `load('...\dpabi.mat')` | DPABI 参数文件所在路径 |
| 第 5 步 | `masking.em` | 单样本 t 检验掩膜（`BrainMask_mm.nii`）的路径 |

## 注意事项

- `ROI_ball_gen` 至少需要传入 `coord`（坐标矩阵）和 `ROIs`（ROI 名称 cell 数组）；省略 `ref_image` / `radius` 时默认使用 DPABI 自带的 3 mm brainmask、半径 9 mm；
- `ROI_ball_gen` 内部会对坐标 X 轴取反（对应 MRIcron 等软件的左右坐标惯例），直接填入文献报告的 MNI 坐标即可；
- 被试图像分辨率需与参考图像 `BrainMask_mm.nii` 一致；
- 结果目录中的 `Masks`、`Results` 临时文件夹会在结果复制后自动删除。

## License

仅供科研使用，使用请注明出处。

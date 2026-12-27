# INT8 MNIST CNN Accelerator

A Verilog implementation of a handwritten digit classifier, with a PyTorch training pipeline and a NumPy integer reference model. The repository includes trained weights and a sample image so you can simulate a complete inference without installing Python.

| Measurement | Result | Scope |
| --- | ---: | --- |
| INT8 test accuracy | 98.16% | Python reference, 9,816 of 10,000 MNIST test images |
| Predicted digit | 7 | RTL simulation, MNIST test image 0 |
| Inference latency | 48,368 cycles | Start acceptance to valid prediction, excluding image loading |
| Simulated time | 483.68 µs | 10 ns testbench clock period |

The clock period is a simulation setting. FPGA timing, resource utilization and power have not been measured.

## Run the RTL simulation

Install Icarus Verilog and run the following commands from the repository root. Keep the working directory at `sim/` during simulation because the ROMs load files from `../data/`.

### PowerShell

~~~powershell
Set-Location sim
$src = Get-ChildItem ../rtl/*.v | Select-Object -ExpandProperty FullName
iverilog -g2012 -s tb_cnn_top -o cnn_sim $src
vvp cnn_sim
~~~

### Bash

~~~bash
cd sim
iverilog -g2012 -s tb_cnn_top -o cnn_sim ../rtl/*.v
vvp cnn_sim
~~~

Expected output for the bundled image

~~~text
Prediction: 7
Total cycles: 48368
Latency: 483680 ns
~~~

To inspect the waveform, run `gtkwave cnn.vcd cnn.gtkw` from `sim/`. The [saved layout](sim/cnn.gtkw) groups signals by stage. Its markers correspond to the bundled testbench.

| Marker | Time | Event |
| --- | ---: | --- |
| A | 1.985 µs | The accelerator accepts the start pulse |
| B | 160.845 µs | Conv1 finishes writing its feature maps |
| C | 445.355 µs | Conv2 finishes writing its feature maps |
| D | 485.665 µs | Argmax asserts prediction_valid |

## Architecture

```mermaid
flowchart LR
    A["28 × 28 image"] --> B["Conv1 + ReLU + pool"]
    B --> C["8 SRAM banks"]
    C --> D["Conv2 + ReLU + pool"]
    D --> E["400 features"]
    E --> F["Fully connected"]
    F --> G["Argmax"]
```

| Stage | Operation | Output shape (C × H × W) |
| --- | --- | --- |
| Conv1 | 8 valid 3 × 3 filters, ReLU, 2 × 2 max pooling, requantization | 8 × 13 × 13 |
| Conv2 | 16 filters across 8 channels, ReLU, 2 × 2 max pooling, requantization | 16 × 5 × 5 |
| Fully connected | 400 signed INT8 inputs per class, INT32 accumulation | 10 scores |
| Argmax | Compare each valid score against the running maximum | 1 digit |

Each [convolution datapath](rtl/conv_datapath.v) uses nine parallel multipliers. A 4 × 4 window supplies four overlapping 3 × 3 patches for one pooled output. Conv2 accumulates all eight input channels before applying ReLU. The [feature SRAM](rtl/feature_sram.v) returns one pixel from each of eight channels in a single 64-bit read.

The [FC controller](rtl/fc_controller.v) fetches the next feature and weight while the MAC processes the current pair. [Argmax](rtl/argmax.v) consumes the ten class scores as they arrive.

### Top-level interface

1. Assert synchronous active-high `rst` for at least one rising edge.
2. While `busy` is low, assert `image_we` and write addresses 0 through 195. Each 32-bit word holds a 2 × 2 tile in row-major order, with the top-left pixel in bits 7–0. Shift each grayscale byte right by one before packing.
3. Deassert `image_we` and pulse `start` for one cycle. [cnn_top](rtl/cnn_top.v) starts Conv2 and FC automatically as each preceding stage finishes.
4. Sample `prediction` when `prediction_valid` is high. Wait for `busy` to fall before loading another image.

## Python workflow

Run these commands from the repository root in a Python environment. To evaluate the included quantized checkpoint without retraining, download the MNIST test split and run the integer reference.

~~~bash
python -m pip install -r requirements.txt
python -c "from torchvision.datasets import MNIST; MNIST('data', train=False, download=True)"
python python/reference.py
~~~

To train a new model and regenerate the hardware inputs, run the following sequence. It overwrites the checkpoints and exported hex files in `data/`.

~~~bash
python python/train.py
python python/quantize.py
python python/export.py
~~~

**Before simulating retrained weights**, check the integer multipliers in `data/cnn_quantized.pth`. The exporter writes the sample image, weights and biases. The bundled RTL uses 138 in [conv1_top.v](rtl/conv1_top.v), 102 in [conv2_top.v](rtl/conv2_top.v) and a shift of 16 set in both top-level convolution modules. Update these constants if quantization changes them.

## Repository guide

| Path | Contents |
| --- | --- |
| [rtl/](rtl/) | Hardware modules and testbenches for the MAC, Conv1 and complete CNN |
| [python/](python/) | Model definition, training, quantization, integer inference and ROM export |
| [data/](data/) | Floating-point and quantized checkpoints, ROM hex files and sample input |
| [sim/](sim/) | GTKWave layout and working directory for simulation |

The downloaded MNIST dataset, generated waveforms, simulator binaries and IDE settings stay local.

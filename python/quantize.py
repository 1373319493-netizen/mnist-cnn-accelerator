import torch
from pathlib import Path
from torchvision import datasets, transforms
from torch.utils.data import DataLoader
from model import CNN

data_dir = Path(__file__).resolve().parent.parent / "data"

model_path = data_dir / "cnn_model.pth"

weights = torch.load(
    model_path,
    map_location="cpu",
    weights_only=True
)
def quantize_weight(weight):
    max_abs = weight.abs().max()

    scale = max_abs / 127 if max_abs > 0 else 1.0

    weight_int8 = torch.round(weight / scale)
    weight_int8 = torch.clamp(weight_int8, -127, 127)
    weight_int8 = weight_int8.to(torch.int8)

    return weight_int8, scale


conv1_weight_int8, conv1_scale = quantize_weight(
    weights["conv1.weight"]
)

conv2_weight_int8, conv2_scale = quantize_weight(
    weights["conv2.weight"]
)

fc_weight_int8, fc_scale = quantize_weight(
    weights["fc.weight"]
)

model = CNN()
model.load_state_dict(weights)
model.eval()

calibration_dataset = datasets.MNIST(
    root=data_dir,
    train=True,
    transform=transforms.ToTensor(),
    download=False
)

calibration_loader = DataLoader(
    dataset=calibration_dataset,
    batch_size=512,
    shuffle=False
)
for images, labels in calibration_loader:
    break

with torch.no_grad():
    x = model.conv1(images)
    x = model.relu(x)
    act1 = model.pool(x)
    act1_max = act1.max()

    act1_scale = act1_max / 127

    x = model.conv2(act1)
    x = model.relu(x)
    act2 = model.pool(x)

    act2_max = act2.max()

    act2_scale = act2_max / 127

    act1_int8 = torch.round(act1 / act1_scale)
    act1_int8 = torch.clamp(act1_int8, 0, 127)
    act1_int8 = act1_int8.to(torch.int8)

    act2_int8 = torch.round(act2 / act2_scale)
    act2_int8 = torch.clamp(act2_int8, 0, 127)
    act2_int8 = act2_int8.to(torch.int8)

def quantize_bias(bias, input_scale, weight_scale):
    bias_scale = input_scale * weight_scale

    bias_int32 = torch.round(bias / bias_scale)

    bias_int32 = bias_int32.to(torch.int32)

    return bias_int32

input_scale = 1.0 / 127

conv1_bias_int32 = quantize_bias(
    weights["conv1.bias"],
    input_scale,
    conv1_scale
)

conv2_bias_int32 = quantize_bias(
    weights["conv2.bias"],
    act1_scale,
    conv2_scale
)

fc_bias_int32 = quantize_bias(
    weights["fc.bias"],
    act2_scale,
    fc_scale
)

conv1_multiplier = (input_scale * conv1_scale) / act1_scale

conv2_multiplier = (act1_scale * conv2_scale) / act2_scale

shift = 16

conv1_multiplier_int = torch.round(
    conv1_multiplier * (1 << shift)
).to(torch.int32)

conv2_multiplier_int = torch.round(
    conv2_multiplier * (1 << shift)
).to(torch.int32)

quantized_params = {
    "conv1.weight": conv1_weight_int8,
    "conv1.bias": conv1_bias_int32,
    "conv1.multiplier": conv1_multiplier_int,

    "conv2.weight": conv2_weight_int8,
    "conv2.bias": conv2_bias_int32,
    "conv2.multiplier": conv2_multiplier_int,

    "fc.weight": fc_weight_int8,
    "fc.bias": fc_bias_int32,

    "shift": shift,

    "input_scale": input_scale,
    "conv1_scale": conv1_scale,
    "conv2_scale": conv2_scale,
    "fc_scale": fc_scale,
    "act1_scale": act1_scale,
    "act2_scale": act2_scale
}

quantized_path = data_dir / "cnn_quantized.pth"

torch.save(quantized_params, quantized_path)


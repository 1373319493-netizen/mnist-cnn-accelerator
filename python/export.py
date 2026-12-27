import torch
import numpy as np
from pathlib import Path
from torchvision import datasets

data_dir = Path(__file__).resolve().parent.parent / "data"

quantized_path = data_dir / "cnn_quantized.pth"

params = torch.load(
    quantized_path,
    map_location="cpu",
    weights_only=True
)

conv1_weight = params["conv1.weight"].numpy()
conv1_bias = params["conv1.bias"].numpy()
conv2_weight = params["conv2.weight"].numpy()
conv2_bias = params["conv2.bias"].numpy()


def export_conv1():
    path = data_dir / "conv1_weight.hex"
    with path.open("w", encoding="ascii") as file:
        for channel in range(8):
            word = (int(conv1_bias[channel]) & 0xFFFFFFFF) << 72
            kernel = conv1_weight[channel, 0].flatten()
            for i, weight in enumerate(kernel):
                word |= (int(weight) & 0xFF) << (8 * i)
            file.write(f"{word:026X}\n")
    print(f"Saved {path} (8 x 104 bits)")


def export_conv2():
    if conv2_weight.shape != (16, 8, 3, 3) or conv2_bias.shape != (16,):
        raise ValueError("Conv2 parameters do not match the ROM dimensions")

    weight_path = data_dir / "conv2_weight.hex"
    with weight_path.open("w", encoding="ascii") as file:
        # ROM address = out_channel * 8 + in_channel. W0 occupies bits [7:0].
        for out_channel in range(16):
            for in_channel in range(8):
                kernel = conv2_weight[out_channel, in_channel].flatten()
                word = 0
                for i, weight in enumerate(kernel):
                    word |= (int(weight) & 0xFF) << (8 * i)
                file.write(f"{word:018X}\n")
    print(f"Saved {weight_path} (128 x 72 bits)")

    bias_path = data_dir / "conv2_bias.hex"
    with bias_path.open("w", encoding="ascii") as file:
        for bias in conv2_bias:
            file.write(f"{int(bias) & 0xFFFFFFFF:08X}\n")
    print(f"Saved {bias_path} (16 x 32 bits)")


def export_fc():
    weights = params["fc.weight"]
    biases = params["fc.bias"]
    if weights.shape != (10, 400) or weights.dtype != torch.int8:
        raise ValueError("FC weights must be a 10 x 400 INT8 tensor")
    if biases.shape != (10,) or biases.dtype != torch.int32:
        raise ValueError("FC biases must be a length-10 INT32 tensor")

    weight_path = data_dir / "fc_weight.hex"
    with weight_path.open("w", encoding="ascii") as file:
        # ROM address = class_id * 400 + index
        for class_weights in weights.tolist():
            for weight in class_weights:
                file.write(f"{weight & 0xFF:02X}\n")
    print(f"Saved {weight_path} (4000 x 8 bits)")

    bias_path = data_dir / "fc_bias.hex"
    with bias_path.open("w", encoding="ascii") as file:
        for bias in biases.tolist():
            file.write(f"{bias & 0xFFFFFFFF:08X}\n")
    print(f"Saved {bias_path} (10 x 32 bits)")


def export_image(index):
    test_dataset = datasets.MNIST(root=data_dir, train=False, download=False)
    image = test_dataset.data[index].numpy()
    image_int8 = (image >> 1).astype(np.int8)

    path = data_dir / "image.hex"
    with path.open("w", encoding="ascii") as file:
        for row in range(0, 28, 2):
            for col in range(0, 28, 2):
                tile = image_int8[row:row + 2, col:col + 2].flatten()
                word = 0
                for i, pixel in enumerate(tile):
                    word |= int(pixel) << (8 * i)
                file.write(f"{word:08X}\n")
    print(f"Saved {path} (196 x 32 bits)")
    print(f"MNIST test index = {index}, label = {test_dataset.targets[index].item()}")


if __name__ == "__main__":
    export_conv1()
    export_conv2()
    export_fc()
    export_image(index=0)

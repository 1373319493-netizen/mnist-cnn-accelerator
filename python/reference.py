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
conv1_multiplier = params["conv1.multiplier"].item()

conv2_weight = params["conv2.weight"].numpy()
conv2_bias = params["conv2.bias"].numpy()
conv2_multiplier = params["conv2.multiplier"].item()

fc_weight = params["fc.weight"].numpy()
fc_bias = params["fc.bias"].numpy()

shift = params["shift"]

test_dataset = datasets.MNIST(
    root=data_dir,
    train=False,
    download=False
)

def conv2d_int8(x, weight, bias):

    in_channels, in_height, in_width = x.shape

    out_channels, _, kernel_height, kernel_width = weight.shape

    out_height = in_height - kernel_height + 1

    out_width = in_width - kernel_width + 1

    output = np.zeros(
        (out_channels, out_height, out_width),
        dtype=np.int32
    )
    for oc in range(out_channels):
        for oh in range(out_height):
            for ow in range(out_width):

                acc = int(bias[oc])

                for ic in range(in_channels):
                    for kh in range(kernel_height):
                        for kw in range(kernel_width):

                            a = int(x[ic, oh + kh, ow + kw])
                            b = int(weight[oc, ic, kh, kw])

                            acc += a * b

                output[oc, oh, ow] = acc

    return output

def relu_int32(x):
    output = np.maximum(x, 0)

    return output

def maxpool2d_int32(x):

    channels, in_height, in_width = x.shape

    out_height = in_height // 2
    out_width = in_width // 2

    output = np.zeros(
        (channels, out_height, out_width),
        dtype=np.int32
    )

    for ch in range(channels):
        for oh in range(out_height):
            for ow in range(out_width):

                ih = oh * 2
                iw = ow * 2

                a = x[ch, ih, iw]
                b = x[ch, ih, iw + 1]
                c = x[ch, ih + 1, iw]
                d = x[ch, ih + 1, iw + 1]

                output[ch, oh, ow] = max(a, b, c, d)

    return output

def requantize(x, multiplier, shift):

    product = x.astype(np.int64) * multiplier

    rounding = 1 << (shift - 1)

    output = (product + rounding) >> shift

    output = np.clip(output, 0, 127)

    output = output.astype(np.int8)

    return output

def fc_int8(x, weight, bias):

    x = x.flatten()

    out_features, in_features = weight.shape

    output = np.zeros(out_features, dtype=np.int32)

    for i in range(out_features):

        acc = int(bias[i])

        for j in range(in_features):

            a = int(x[j])
            b = int(weight[i, j])

            acc += a * b

        output[i] = acc

    return output

def cnn_int8(x):

    x = conv2d_int8(x, conv1_weight, conv1_bias)
    x = relu_int32(x)
    x = maxpool2d_int32(x)
    x = requantize(x, conv1_multiplier, shift)

    x = conv2d_int8(x, conv2_weight, conv2_bias)
    x = relu_int32(x)
    x = maxpool2d_int32(x)
    x = requantize(x, conv2_multiplier, shift)

    x = fc_int8(x, fc_weight, fc_bias)

    return x

if __name__ == "__main__":

    correct = 0
    total = len(test_dataset)

    for i in range(total):

        image = test_dataset.data[i].numpy()
        label = test_dataset.targets[i].item()

        image_int8 = (image >> 1).astype(np.int8)
        image_int8 = np.expand_dims(image_int8, axis=0)

        output = cnn_int8(image_int8)

        predicted = np.argmax(output)

        if predicted == label:
            correct += 1

    accuracy = 100 * correct / total

    print(f"Correct: {correct}/{total}")
    print(f"INT8 Accuracy: {accuracy:.2f}%")

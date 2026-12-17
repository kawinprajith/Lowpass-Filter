 
import numpy as np
import matplotlib.pyplot as plt

# Sampling frequency
Fs = 100e6  # 100 MHz

# Read FIR output samples
# Read FIR output samples and handle unknown values (x)
data = np.genfromtxt(
    "fir_output.csv",
    delimiter=",",
    skip_header=1,
    dtype=float
)

# Remove invalid samples (NaN)
data = data[np.isfinite(data)]

print("Valid samples:", len(data))

# Remove initial pipeline settling samples
data = data[100:]

# Remove DC component
data = data - np.mean(data)

# Apply Hann window
window = np.hanning(len(data))
windowed_data = data * window

# Perform FFT
N = len(data)
fft_result = np.fft.rfft(windowed_data)

# Frequency axis
freq = np.fft.rfftfreq(N, d=1/Fs)

# Single-sided magnitude spectrum
magnitude = 2 * np.abs(fft_result) / np.sum(window)

# Convert to relative dB
magnitude_db = 20 * np.log10(
    magnitude / np.max(magnitude) + 1e-12
)

# Plot frequency spectrum
plt.figure(figsize=(12, 6))

plt.plot(freq / 1e6, magnitude_db)

plt.title("FIR Output Frequency Spectrum")
plt.xlabel("Frequency (MHz)")
plt.ylabel("Magnitude (dB)")

plt.xlim(0, 50)
plt.ylim(-100, 5)

plt.grid(True)
plt.tight_layout()
plt.show()


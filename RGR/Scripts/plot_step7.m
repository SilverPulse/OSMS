% Парсинг файла rgr_step7.txt и визуализация зашумленного сигнала (пункт 7)
filename = 'rgr_step7.txt';
fid = fopen(filename, 'r');
assert(fid ~= -1, 'Не найден файл %s. Сначала запустите программу на C.', filename);

text_val = '';
G = 31;
L = 98;
M = 7;
N = 10;
sig_len = 0;
start_sample = 0;
buf_len = 0;
sigma = 0;
signal_buf = [];
noisy_signal = [];

while ~feof(fid)
    line = strtrim(fgetl(fid));
    if ~ischar(line) || isempty(line)
        continue;
    end
    if startsWith(line, 'TEXT=')
        text_val = extractAfter(line, 'TEXT=');
    elseif startsWith(line, 'G=')
        G = str2double(extractAfter(line, 'G='));
    elseif startsWith(line, 'L=')
        L = str2double(extractAfter(line, 'L='));
    elseif startsWith(line, 'M=')
        M = str2double(extractAfter(line, 'M='));
    elseif startsWith(line, 'N=')
        N = str2double(extractAfter(line, 'N='));
    elseif startsWith(line, 'SIG_LEN=')
        sig_len = str2double(extractAfter(line, 'SIG_LEN='));
    elseif startsWith(line, 'START_SAMPLE=')
        start_sample = str2double(extractAfter(line, 'START_SAMPLE='));
    elseif startsWith(line, 'BUF_LEN=')
        buf_len = str2double(extractAfter(line, 'BUF_LEN='));
    elseif startsWith(line, 'SIGMA=')
        sigma = str2double(extractAfter(line, 'SIGMA='));
    elseif startsWith(line, 'SIGNAL_BUF=')
        raw_sig = strtrim(extractAfter(line, 'SIGNAL_BUF='));
        signal_buf = sscanf(raw_sig, '%d');
        signal_buf = signal_buf(:).';
    elseif startsWith(line, 'NOISY_SIGNAL=')
        raw_noisy = strtrim(extractAfter(line, 'NOISY_SIGNAL='));
        noisy_signal = sscanf(raw_noisy, '%f');
        noisy_signal = noisy_signal(:).';
    end
end
fclose(fid);

assert(~isempty(noisy_signal) && length(noisy_signal) == buf_len, ...
       'Ошибка парсинга зашумленного сигнала.');

n_idx = 0:buf_len-1;
end_sample = start_sample + sig_len - 1;

figure('Name', 'РГР: Пункт 7 (Зашумленный принятый сигнал)', 'Color', 'w');

subplot(2, 1, 1);
stairs(n_idx, signal_buf, 'LineWidth', 1.4, 'Color', [0.00 0.45 0.78]);
hold on;
if start_sample > 0
    xline(start_sample - 0.5, '--', 'Color', [0.10 0.62 0.25], 'LineWidth', 1.1);
end
xline(end_sample + 0.5, '--', 'Color', [0.85 0.20 0.20], 'LineWidth', 1.1);
hold off;
ylim([-0.2, 1.35]);
xlim([-0.5, buf_len - 0.5]);
yticks([0 1]);
grid on;
xlabel('Номер отсчета');
ylabel('Амплитуда');
title(sprintf('Исходный буфер Signal (старт с %d, длина %d)', start_sample, sig_len));

subplot(2, 1, 2);
plot(n_idx, noisy_signal, 'LineWidth', 1.0, 'Color', [0.80 0.22 0.22]);
hold on;
if start_sample > 0
    xline(start_sample - 0.5, '--', 'Color', [0.10 0.62 0.25], 'LineWidth', 1.1);
end
xline(end_sample + 0.5, '--', 'Color', [0.85 0.20 0.20], 'LineWidth', 1.1);
hold off;
xlim([-0.5, buf_len - 0.5]);
grid on;
xlabel('Номер отсчета');
ylabel('Амплитуда');
title(sprintf('Зашумленный сигнал (AWGN, \\mu = 0, \\sigma = %.4f, "%s")', sigma, text_val));
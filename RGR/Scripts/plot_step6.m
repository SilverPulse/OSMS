% Парсинг файла rgr_step6.txt и визуализация буфера Signal (пункт 6)
filename = 'rgr_step6.txt';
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
signal_buf = [];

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
    elseif startsWith(line, 'SIGNAL_BUF=')
        raw_sig = strtrim(extractAfter(line, 'SIGNAL_BUF='));
        signal_buf = sscanf(raw_sig, '%d');
        signal_buf = signal_buf(:).';
    end
end
fclose(fid);

assert(~isempty(signal_buf) && length(signal_buf) == buf_len, 'Ошибка парсинга буфера Signal.');

end_sample = start_sample + sig_len - 1;

figure('Name', 'РГР: Пункт 6 (Буфер Signal со сдвигом)', 'Color', 'w');
stairs(0:buf_len-1, signal_buf, 'LineWidth', 1.6, 'Color', [0.00 0.45 0.78]);
hold on;

if start_sample > 0
    xline(start_sample - 0.5, '--', 'Color', [0.10 0.62 0.25], 'LineWidth', 1.3);
end
xline(end_sample + 0.5, '--', 'Color', [0.85 0.20 0.20], 'LineWidth', 1.3);
hold off;

ylim([-0.2, 1.35]);
xlim([-0.5, buf_len - 0.5]);
yticks([0 1]);
grid on;
xlabel('Номер отсчета в буфере Signal');
ylabel('Амплитуда (0 / 1)');
title(sprintf('Буфер Signal (длина %d): старт сигнала с отсчета %d (длина пакета %d)', ...
      buf_len, start_sample, sig_len));
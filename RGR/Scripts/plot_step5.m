% Парсинг файла rgr_step5.txt и визуализация временных отсчетов сигнала (пункт 5)
filename = 'rgr_step5.txt';
fid = fopen(filename, 'r');
assert(fid ~= -1, 'Не найден файл %s. Сначала запустите программу на C.', filename);

text_val = '';
G = 31;
L = 98;
M = 7;
total_bits = 0;
N = 10;
total_samples = 0;
samples = [];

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
    elseif startsWith(line, 'TOTAL_BITS=')
        total_bits = str2double(extractAfter(line, 'TOTAL_BITS='));
    elseif startsWith(line, 'N=')
        N = str2double(extractAfter(line, 'N='));
    elseif startsWith(line, 'TOTAL_SAMPLES=')
        total_samples = str2double(extractAfter(line, 'TOTAL_SAMPLES='));
    elseif startsWith(line, 'SAMPLES=')
        raw_samples = strtrim(extractAfter(line, 'SAMPLES='));
        samples = sscanf(raw_samples, '%d');
        samples = samples(:).';
    end
end
fclose(fid);

assert(~isempty(samples) && length(samples) == total_samples, 'Ошибка парсинга отсчетов из файла.');

gold_samples_end = G * N;
data_samples_end = (G + L) * N;

figure('Name', 'РГР: Пункт 5 (Временные отсчеты сигнала)', 'Color', 'w');
hold on;

% 1. Преамбула Голда во временных отсчетах
stairs(0:gold_samples_end-1, samples(1:gold_samples_end), ...
       'LineWidth', 1.8, 'Color', [0.10 0.62 0.25]);

% 2. Полезные данные ASCII во временных отсчетах
stairs(gold_samples_end-1:data_samples_end-1, ...
       [samples(gold_samples_end), samples(gold_samples_end+1:data_samples_end)], ...
       'LineWidth', 1.6, 'Color', [0.00 0.45 0.78]);

% 3. CRC во временных отсчетах
stairs(data_samples_end-1:total_samples-1, ...
       [samples(data_samples_end), samples(data_samples_end+1:total_samples)], ...
       'LineWidth', 1.8, 'Color', [0.85 0.20 0.20]);

xline(gold_samples_end - 0.5, '--', 'Color', [0.10 0.62 0.25], 'LineWidth', 1.1);
xline(data_samples_end - 0.5, '--', 'Color', [0.85 0.20 0.20], 'LineWidth', 1.1);

hold off;
ylim([-0.2, 1.35]);
xlim([-0.5, total_samples - 0.5]);
yticks([0 1]);
grid on;
xlabel('Номер временного отсчета (семпла)');
ylabel('Амплитуда сигнала (0 / 1)');
title(sprintf('Временные отсчеты (%s): N=%d отсч./бит, всего %d отсчетов (%d бит)', ...
      text_val, N, total_samples, total_bits));
legend({'Голд (31 бит)', 'Данные ASCII (98 бит)', 'CRC (7 бит)'}, 'Location', 'best');
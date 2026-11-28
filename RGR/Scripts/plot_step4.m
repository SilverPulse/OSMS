% Парсинг файла rgr_step4.txt и визуализация кадра [Код Голда + Данные + CRC] (пункт 4)
filename = 'rgr_step4.txt';
fid = fopen(filename, 'r');
assert(fid ~= -1, 'Не найден файл %s. Сначала запустите программу на C.', filename);

text_val = '';
G = 31;
L = 0;
M = 7;
total_len = 0;
tx_frame = [];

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
    elseif startsWith(line, 'TOTAL_LEN=')
        total_len = str2double(extractAfter(line, 'TOTAL_LEN='));
    elseif startsWith(line, 'TX_FRAME=')
        raw_bits = strtrim(extractAfter(line, 'TX_FRAME='));
        tx_frame = sscanf(raw_bits, '%d');
        tx_frame = tx_frame(:).';
    end
end
fclose(fid);

assert(~isempty(tx_frame) && length(tx_frame) == total_len, 'Ошибка парсинга кадра из файла.');

idx_gold_end = G;
idx_data_end = G + L;

figure('Name', 'РГР: Пункт 4 (Кадр: Голд + Данные + CRC)', 'Color', 'w');
hold on;

stairs(0:idx_gold_end-1, tx_frame(1:idx_gold_end), ...
       'LineWidth', 2.0, 'Color', [0.10 0.62 0.25]);

stairs(idx_gold_end-1:idx_data_end-1, ...
       [tx_frame(idx_gold_end), tx_frame(idx_gold_end+1:idx_data_end)], ...
       'LineWidth', 1.8, 'Color', [0.00 0.45 0.78]);

stairs(idx_data_end-1:total_len-1, ...
       [tx_frame(idx_data_end), tx_frame(idx_data_end+1:total_len)], ...
       'LineWidth', 2.0, 'Color', [0.85 0.20 0.20]);

xline(idx_gold_end - 0.5, '--', 'Color', [0.10 0.62 0.25], 'LineWidth', 1.2);
xline(idx_data_end - 0.5, '--', 'Color', [0.85 0.20 0.20], 'LineWidth', 1.2);

hold off;
ylim([-0.2, 1.35]);
xlim([-0.5, total_len - 0.5]);
yticks([0 1]);
grid on;
xlabel('Индекс бита');
ylabel('Уровень сигнала (0 / 1)');
title(sprintf('Битовая последовательность из [%s]: Голд (G=%d) + Данные (L=%d) + CRC (M=%d) = %d бит', ...
      text_val, G, L, M, total_len));
legend({'Код Голда (G=31)', 'Данные ASCII (L=98)', 'CRC (M=7)'}, 'Location', 'best');
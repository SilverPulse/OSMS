% Парсинг файла rgr_step3.txt и визуализация пакета [данные + CRC] (пункт 3)
filename = 'rgr_step3.txt';
fid = fopen(filename, 'r');
assert(fid ~= -1, 'Не найден файл %s. Сначала запустите программу на C.', filename);

text_val = '';
L = 0;
M = 7;
frame_len = 0;
crc_str = '';
frame_bits = [];

while ~feof(fid)
    line = strtrim(fgetl(fid));
    if ~ischar(line) || isempty(line)
        continue;
    end
    if startsWith(line, 'TEXT=')
        text_val = extractAfter(line, 'TEXT=');
    elseif startsWith(line, 'L=')
        L = str2double(extractAfter(line, 'L='));
    elseif startsWith(line, 'M=')
        M = str2double(extractAfter(line, 'M='));
    elseif startsWith(line, 'FRAME_LEN=')
        frame_len = str2double(extractAfter(line, 'FRAME_LEN='));
    elseif startsWith(line, 'CRC=')
        crc_str = strrep(strtrim(extractAfter(line, 'CRC=')), ' ', '');
    elseif startsWith(line, 'FRAME_BITS=')
        raw_bits = strtrim(extractAfter(line, 'FRAME_BITS='));
        frame_bits = sscanf(raw_bits, '%d');
        frame_bits = frame_bits(:).';
    end
end
fclose(fid);

assert(~isempty(frame_bits) && length(frame_bits) == frame_len, 'Ошибка парсинга пакета из файла.');

figure('Name', 'РГР: Пункт 3 (Пакет данные + CRC)', 'Color', 'w');
stairs(0:L-1, frame_bits(1:L), 'LineWidth', 1.8, 'Color', [0.0 0.45 0.78]);
hold on;
stairs(L-1:frame_len-1, [frame_bits(L), frame_bits(L+1:end)], ...
       'LineWidth', 2.0, 'Color', [0.85 0.2 0.2]);
xline(L - 0.5, '--', 'Color', [0.85 0.2 0.2], 'LineWidth', 1.2);
hold off;

ylim([-0.2, 1.35]);
xlim([-0.5, frame_len - 0.5]);
yticks([0 1]);
grid on;
xlabel('Индекс бита');
ylabel('Уровень сигнала (0 / 1)');
title(sprintf('Битовая последовательность из [%s] + CRC (%s): L=%d, M=%d, всего %d бит', ...
      text_val, crc_str, L, M, frame_len));
legend({'Данные (L бит)', 'CRC (M бит)'}, 'Location', 'best');
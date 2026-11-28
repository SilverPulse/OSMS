% Парсинг файла rgr_step2.txt и визуализация ASCII-последовательности (пункт 1-2)
filename = 'rgr_step2.txt';
fid = fopen(filename, 'r');
assert(fid ~= -1, 'Не найден файл %s. Сначала запустите программу на C.', filename);

text_val = '';
L = 0;
bits_per_char = 7;
bits = [];

while ~feof(fid)
    line = strtrim(fgetl(fid));
    if ~ischar(line) || isempty(line)
        continue;
    end
    if startsWith(line, 'TEXT=')
        text_val = extractAfter(line, 'TEXT=');
    elseif startsWith(line, 'L=')
        L = str2double(extractAfter(line, 'L='));
    elseif startsWith(line, 'BITS_PER_CHAR=')
        bits_per_char = str2double(extractAfter(line, 'BITS_PER_CHAR='));
    elseif startsWith(line, 'BITS=')
        raw_bits = strtrim(extractAfter(line, 'BITS='));
        bits = sscanf(raw_bits, '%d');
        bits = bits(:).'; % строка 1xL
    end
end
fclose(fid);

assert(~isempty(bits) && length(bits) == L, 'Ошибка парсинга битов из файла.');

figure('Name', 'РГР: Пункты 1-2 (ASCII кодирование)', 'Color', 'w');
stairs(0:L-1, bits, 'LineWidth', 1.8, 'Color', [0.0 0.45 0.78]);
hold on;

for k = bits_per_char:bits_per_char:(L-1)
    xline(k - 0.5, '--', 'Color', [0.65 0.65 0.65], 'LineWidth', 1);
end
hold off;

ylim([-0.2, 1.35]);
xlim([-0.5, L - 0.5]);
yticks([0 1]);
grid on;
xlabel('Индекс бита');
ylabel('Уровень сигнала (0 / 1)');
title(sprintf('ASCII-последовательность ("%s"), L = %d бит', text_val, L));

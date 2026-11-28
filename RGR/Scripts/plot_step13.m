% Парсинг файла rgr_step13.txt и визуализация спектров (пункт 13)
filename = 'rgr_step13.txt';
fid = fopen(filename, 'r');
assert(fid ~= -1, 'Не найден файл %s. Сначала запустите программу на C.', filename);

sigma = 0;
n_short = 5;
n_mid = 10;
n_long = 20;
tx_buf = [];
rx_noisy = [];
sig_short = [];
sig_mid = [];
sig_long = [];

while ~feof(fid)
    line = strtrim(fgetl(fid));
    if ~ischar(line) || isempty(line)
        continue;
    end
    if startsWith(line, 'SIGMA=')
        sigma = str2double(extractAfter(line, 'SIGMA='));
    elseif startsWith(line, 'N_SHORT=')
        n_short = str2double(extractAfter(line, 'N_SHORT='));
    elseif startsWith(line, 'N_MID=')
        n_mid = str2double(extractAfter(line, 'N_MID='));
    elseif startsWith(line, 'N_LONG=')
        n_long = str2double(extractAfter(line, 'N_LONG='));
    elseif startsWith(line, 'TX_BUF=')
        tx_buf = sscanf(strtrim(extractAfter(line, 'TX_BUF=')), '%f').';
    elseif startsWith(line, 'RX_NOISY=')
        rx_noisy = sscanf(strtrim(extractAfter(line, 'RX_NOISY=')), '%f').';
    elseif startsWith(line, 'SIG_SHORT=')
        sig_short = sscanf(strtrim(extractAfter(line, 'SIG_SHORT=')), '%f').';
    elseif startsWith(line, 'SIG_MID=')
        sig_mid = sscanf(strtrim(extractAfter(line, 'SIG_MID=')), '%f').';
    elseif startsWith(line, 'SIG_LONG=')
        sig_long = sscanf(strtrim(extractAfter(line, 'SIG_LONG=')), '%f').';
    end
end
fclose(fid);

Nfft = 8192;
f_norm = (0:(Nfft/2 - 1)) / Nfft;

% 1. Спектр передаваемого и принимаемого (зашумленного) сигналов
tx_ac = tx_buf - mean(tx_buf);
rx_ac = rx_noisy - mean(rx_noisy);

spec_tx = abs(fft(tx_ac, Nfft)) / length(tx_ac);
spec_rx = abs(fft(rx_ac, Nfft)) / length(rx_ac);

figure('Name', 'Пункт 13: Спектры передаваемого и принимаемого сигналов', 'Color', 'w');
plot(f_norm, spec_rx(1:Nfft/2), 'LineWidth', 1.1, 'Color', [0.85 0.25 0.25]);
hold on;
plot(f_norm, spec_tx(1:Nfft/2), 'LineWidth', 1.4, 'Color', [0.00 0.45 0.78]);
hold off;
grid on;
xlim([0, 0.35]);
xlabel('Нормированная частота f / f_s');
ylabel('Амплитудный спектр |S(f)|');
title(sprintf('Спектр передаваемого и принимаемого сигналов (\\sigma = %.2f)', sigma));
legend({'Принимаемый сигнал (зашумленный)', 'Передаваемый сигнал'}, 'Location', 'northeast');

short_ac = sig_short - mean(sig_short);
mid_ac   = sig_mid   - mean(sig_mid);
long_ac  = sig_long  - mean(sig_long);

spec_short = movmean(abs(fft(short_ac, Nfft)) / length(short_ac), 35);
spec_mid   = movmean(abs(fft(mid_ac,   Nfft)) / length(mid_ac),   35);
spec_long  = movmean(abs(fft(long_ac,  Nfft)) / length(long_ac),  35);

figure('Name', 'Пункт 13: Спектры сигналов с разной длительностью символа', 'Color', 'w');
plot(f_norm, spec_short(1:Nfft/2), 'LineWidth', 1.8, 'Color', [0.85 0.22 0.22]);
hold on;
plot(f_norm, spec_mid(1:Nfft/2),   'LineWidth', 1.8, 'Color', [0.00 0.45 0.78]);
plot(f_norm, spec_long(1:Nfft/2),  'LineWidth', 1.8, 'Color', [0.10 0.62 0.25]);
hold off;
grid on;
xlim([0, 0.25]);
xlabel('Нормированная частота f / f_s');
ylabel('Амплитудный спектр |S(f)|');
title('Спектры сигналов с короткими, средними и длинными символами');
legend({sprintf('Короткие символы (N/2 = %d)', n_short), ...
        sprintf('Средние символы (N = %d)', n_mid), ...
        sprintf('Длинные символы (2N = %d)', n_long)}, ...
       'Location', 'northeast');
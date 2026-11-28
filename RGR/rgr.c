#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

/* =========================================================================
 *          Константы и параметры варианта №24 ИКС-431, Богдан Шаимов
 * ========================================================================= */

#define MAX_BITS        4096
#define MAX_SAMPLES     131072
#define MAX_TEXT_LEN    256
#define BITS_PER_CHAR   7
#define TARGET_TEXT     "Bogdan Shaimov"

#ifndef M_PI
#define M_PI 3.14159265358979323846
#endif

// Пункт 5: длительность символа в отсчетах (N)
#define SAMPLES_PER_BIT 10

// Пункт 3: порождающий полином CRC (вариант 24)
// G(x) = x^7 + x^5 + x^4 + x^3 + x^2 -> делитель 10111100 (n = 8 бит, M = 7 бит)
#define CRC_POLY_BITS   8
#define CRC_LEN         (CRC_POLY_BITS - 1)

// Пункт 4: генератор кода Голда (вариант 24, группа ИКС-431)
// m = 5, период G = 31 бит, X1 = 24 (11000), Y1 = 31 (11111)
#define GOLD_M          5
#define GOLD_LEN        ((1 << GOLD_M) - 1)
#define GOLD_SEED_X     24
#define GOLD_SEED_Y     31
#define GOLD_X_TAP1     3
#define GOLD_X_TAP2     4
#define GOLD_Y_TAP1     1
#define GOLD_Y_TAP2     4

static const int CRC_DIVISOR[CRC_POLY_BITS] = {1, 0, 1, 1, 1, 1, 0, 0};

/* =========================================================================
 *                        Функции обработки сигнала
 * ========================================================================= */

// Пункт 2: ASCII-кодер (7 бит на символ, MSB -> LSB)
int encode_ascii_7bit(const char *text, int bits_out[]) {
    int idx = 0;
    int len = (int)strlen(text);

    for (int i = 0; i < len; i++) {
        unsigned char ch = (unsigned char)text[i];
        for (int b = BITS_PER_CHAR - 1; b >= 0; b--) {
            bits_out[idx++] = (ch >> b) & 1;
        }
    }
    return idx;
}

// Пункт 3: генератор CRC-7
void compute_crc7(const int data_bits[], int data_len, int crc_out[]) {
    int work[MAX_BITS] = {0};

    for (int i = 0; i < data_len; i++) {
        work[i] = data_bits[i] & 1;
    }

    for (int i = 0; i < data_len; i++) {
        if (work[i] == 1) {
            for (int j = 0; j < CRC_POLY_BITS; j++) {
                work[i + j] ^= CRC_DIVISOR[j];
            }
        }
    }

    for (int i = 0; i < CRC_LEN; i++) {
        crc_out[i] = work[data_len + i] & 1;
    }
}

// Пункт 3: добавление CRC к битам данных -> [данные (L) + CRC (M)]
int append_crc(const int data_bits[], int data_len, const int crc_bits[], int frame_out[]) {
    for (int i = 0; i < data_len; i++) {
        frame_out[i] = data_bits[i];
    }
    for (int i = 0; i < CRC_LEN; i++) {
        frame_out[data_len + i] = crc_bits[i];
    }
    return data_len + CRC_LEN;
}

static void init_lfsr5(int reg[GOLD_M], int seed) {
    for (int i = 0; i < GOLD_M; i++) {
        int shift = GOLD_M - 1 - i;
        reg[i] = (seed >> shift) & 1;
    }
}

static int step_lfsr5(int reg[GOLD_M], int tap1, int tap2) {
    int tail = reg[GOLD_M - 1];
    int fb = (reg[tap1] ^ reg[tap2]) & 1;

    for (int i = GOLD_M - 1; i > 0; i--) {
        reg[i] = reg[i - 1];
    }
    reg[0] = fb;
    return tail;
}

// Пункт 4: генерация последовательности Голда длиной G = 31 бит
void generate_gold_sequence(int seed_x, int seed_y, int gold_out[]) {
    int reg_x[GOLD_M] = {0};
    int reg_y[GOLD_M] = {0};

    init_lfsr5(reg_x, seed_x);
    init_lfsr5(reg_y, seed_y);

    for (int i = 0; i < GOLD_LEN; i++) {
        int out_x = step_lfsr5(reg_x, GOLD_X_TAP1, GOLD_X_TAP2);
        int out_y = step_lfsr5(reg_y, GOLD_Y_TAP1, GOLD_Y_TAP2);
        gold_out[i] = (out_x ^ out_y) & 1;
    }
}

// Пункт 4: сборка блока битов [Код Голда (G) + Данные (L) + CRC (M)]
int build_sync_frame(const int gold_bits[], int gold_len,
                     const int payload_bits[], int payload_len,
                     int tx_frame_out[]) {
    for (int i = 0; i < gold_len; i++) {
        tx_frame_out[i] = gold_bits[i];
    }
    for (int i = 0; i < payload_len; i++) {
        tx_frame_out[gold_len + i] = payload_bits[i];
    }
    return gold_len + payload_len;
}

// Пункт 5: перевод битов во временные отсчеты
int bits_to_samples(const int bits[], int total_bits, int n_samples_per_bit, int samples_out[]) {
    int out_idx = 0;
    for (int i = 0; i < total_bits; i++) {
        int val = bits[i] & 1;
        for (int s = 0; s < n_samples_per_bit; s++) {
            samples_out[out_idx++] = val;
        }
    }
    return out_idx;
}

// Пункт 6: вставка сигнала в нулевой буфер удвоенной длины по смещению start_idx
int insert_into_double_buffer(const int sig[], int sig_len, int start_idx, int buf_out[]) {
    int buf_len = 2 * sig_len;
    for (int i = 0; i < buf_len; i++) {
        buf_out[i] = 0;
    }
    for (int i = 0; i < sig_len; i++) {
        buf_out[start_idx + i] = sig[i];
    }
    return buf_len;
}

static double rand_normal(double sigma) {
    double u1 = ((double)rand() + 1.0) / ((double)RAND_MAX + 1.0);
    double u2 = ((double)rand() + 1.0) / ((double)RAND_MAX + 1.0);
    double z0 = sqrt(-2.0 * log(u1)) * cos(2.0 * M_PI * u2);
    return sigma * z0;
}

// Пункт 7: генерация гауссовского шума N(0, sigma) и сложение с сигналом
void add_awgn_noise(const int signal_buf[], int buf_len, double sigma,
                    double noise_out[], double noisy_out[]) {
    for (int i = 0; i < buf_len; i++) {
        double n = rand_normal(sigma);
        noise_out[i] = n;
        noisy_out[i] = (double)signal_buf[i] + n;
    }
}

// Пункт 8: корреляционный приемник
int correlation_receiver(const double rx_signal[], int rx_len,
                         const int gold_bits[], int gold_len,
                         int n_samples_per_bit,
                         double trimmed_out[], int *trimmed_len_out) {
    int ref_samples[MAX_BITS] = {0};
    int ref_len = bits_to_samples(gold_bits, gold_len, n_samples_per_bit, ref_samples);

    int max_shift = rx_len - ref_len;
    int start_sample = 0;
    double max_corr = -1e30;

    for (int shift = 0; shift <= max_shift; shift++) {
        double sum = 0.0;
        for (int k = 0; k < ref_len; k++) {
            double ref_bipolar = 2.0 * (double)ref_samples[k] - 1.0;
            double rx_bipolar = 2.0 * rx_signal[shift + k] - 1.0;
            sum += ref_bipolar * rx_bipolar;
        }
        if (sum > max_corr) {
            max_corr = sum;
            start_sample = shift;
        }
    }

    int new_len = rx_len - start_sample;
    for (int i = 0; i < new_len; i++) {
        trimmed_out[i] = rx_signal[start_sample + i];
    }
    *trimmed_len_out = new_len;

    return start_sample;
}

// Пункт 9: демодуляция
int demodulate_bits(const double samples[], int samples_len,
                    int n_samples_per_bit, int total_bits,
                    int bits_out[]) {
    int available_bits = samples_len / n_samples_per_bit;
    int bits_to_decode = (available_bits < total_bits) ? available_bits : total_bits;
    double threshold = (double)n_samples_per_bit / 2.0;

    for (int b = 0; b < total_bits; b++) {
        if (b < bits_to_decode) {
            double acc = 0.0;
            int base = b * n_samples_per_bit;
            for (int s = 0; s < n_samples_per_bit; s++) {
                acc += samples[base + s];
            }
            bits_out[b] = (acc >= threshold) ? 1 : 0;
        } else {
            bits_out[b] = 0;
        }
    }

    return total_bits;
}

// Пункт 10: удаление G бит синхропоследовательности Голда
int strip_sync_bits(const int rx_bits[], int total_bits, int gold_len, int payload_out[]) {
    int payload_len = total_bits - gold_len;
    for (int i = 0; i < payload_len; i++) {
        payload_out[i] = rx_bits[gold_len + i];
    }
    return payload_len;
}

// Пункт 11: проверка корректности принятых данных по CRC (1 — без ошибок, 0 — ошибка)
int verify_crc7(const int payload_bits[], int data_len, int remainder_out[]) {
    int work[MAX_BITS] = {0};
    int total_len = data_len + CRC_LEN;

    for (int i = 0; i < total_len; i++) {
        work[i] = payload_bits[i] & 1;
    }

    for (int i = 0; i < data_len; i++) {
        if (work[i] == 1) {
            for (int j = 0; j < CRC_POLY_BITS; j++) {
                work[i + j] ^= CRC_DIVISOR[j];
            }
        }
    }

    int has_error = 0;
    for (int i = 0; i < CRC_LEN; i++) {
        remainder_out[i] = work[data_len + i] & 1;
        if (remainder_out[i] != 0) {
            has_error = 1;
        }
    }

    return !has_error;
}

// Пункт 12: ASCII-декодер (восстановление строки из L бит)
int decode_ascii_7bit(const int payload_bits[], int data_len, char text_out[]) {
    int char_count = data_len / BITS_PER_CHAR;

    for (int c = 0; c < char_count; c++) {
        unsigned char ch = 0;
        int base = c * BITS_PER_CHAR;
        for (int b = 0; b < BITS_PER_CHAR; b++) {
            ch = (unsigned char)((ch << 1) | (payload_bits[base + b] & 1));
        }
        text_out[c] = (char)ch;
    }
    text_out[char_count] = '\0';

    return char_count;
}

/* =========================================================================
 *                  Экспорт данных в файлы для визуализации в MATLAB
 * ========================================================================= */

static void write_int_array(FILE *f, const char *key, const int arr[], int len) {
    fprintf(f, "%s=", key);
    for (int i = 0; i < len; i++) {
        fprintf(f, "%d%s", arr[i], (i + 1 < len) ? " " : "");
    }
    fprintf(f, "\n");
}

static void write_double_array(FILE *f, const char *key, const double arr[], int len) {
    fprintf(f, "%s=", key);
    for (int i = 0; i < len; i++) {
        fprintf(f, "%.6f%s", arr[i], (i + 1 < len) ? " " : "");
    }
    fprintf(f, "\n");
}

void save_step2_file(const char *filename, const char *text, const int bits[], int L) {
    FILE *f = fopen(filename, "w");
    if (!f) { perror(filename); return; }

    fprintf(f, "TEXT=%s\nL=%d\nBITS_PER_CHAR=%d\n", text, L, BITS_PER_CHAR);
    write_int_array(f, "BITS", bits, L);
    fclose(f);
}

void save_step4_file(const char *filename, const char *text,
                     int G, int L, int M, int total_bits,
                     const int gold_bits[], const int tx_frame[]) {
    FILE *f = fopen(filename, "w");
    if (!f) { perror(filename); return; }

    fprintf(f, "TEXT=%s\nG=%d\nL=%d\nM=%d\nTOTAL_LEN=%d\n", text, G, L, M, total_bits);
    write_int_array(f, "GOLD_BITS", gold_bits, G);
    write_int_array(f, "TX_FRAME", tx_frame, total_bits);
    fclose(f);
}

void save_step5_file(const char *filename, const char *text,
                     int G, int L, int M, int total_bits, int N,
                     int total_samples, const int samples[]) {
    FILE *f = fopen(filename, "w");
    if (!f) { perror(filename); return; }

    fprintf(f, "TEXT=%s\nG=%d\nL=%d\nM=%d\nTOTAL_BITS=%d\nN=%d\nTOTAL_SAMPLES=%d\n",
            text, G, L, M, total_bits, N, total_samples);
    write_int_array(f, "SAMPLES", samples, total_samples);
    fclose(f);
}

void save_step6_file(const char *filename, const char *text,
                     int G, int L, int M, int N,
                     int sig_len, int start_sample, int buf_len,
                     const int signal_buf[]) {
    FILE *f = fopen(filename, "w");
    if (!f) { perror(filename); return; }

    fprintf(f, "TEXT=%s\nG=%d\nL=%d\nM=%d\nN=%d\nSIG_LEN=%d\nSTART_SAMPLE=%d\nBUF_LEN=%d\n",
            text, G, L, M, N, sig_len, start_sample, buf_len);
    write_int_array(f, "SIGNAL_BUF", signal_buf, buf_len);
    fclose(f);
}

void save_step7_file(const char *filename, const char *text,
                     int G, int L, int M, int N,
                     int sig_len, int start_sample, int buf_len,
                     double sigma, const int signal_buf[], const double noisy_signal[]) {
    FILE *f = fopen(filename, "w");
    if (!f) { perror(filename); return; }

    fprintf(f, "TEXT=%s\nG=%d\nL=%d\nM=%d\nN=%d\nSIG_LEN=%d\nSTART_SAMPLE=%d\nBUF_LEN=%d\nSIGMA=%.6f\n",
            text, G, L, M, N, sig_len, start_sample, buf_len, sigma);
    write_int_array(f, "SIGNAL_BUF", signal_buf, buf_len);
    write_double_array(f, "NOISY_SIGNAL", noisy_signal, buf_len);
    fclose(f);
}

void save_step13_file(const char *filename, double sigma, int buf_len,
                      const int tx_buf[], const double rx_noisy[],
                      int n_short, int len_short, const int sig_short[],
                      int n_mid,   int len_mid,   const int sig_mid[],
                      int n_long,  int len_long,  const int sig_long[]) {
    FILE *f = fopen(filename, "w");
    if (!f) { perror(filename); return; }

    fprintf(f, "SIGMA=%.6f\nBUF_LEN=%d\nN_SHORT=%d\nN_MID=%d\nN_LONG=%d\n",
            sigma, buf_len, n_short, n_mid, n_long);
    write_int_array(f, "TX_BUF", tx_buf, buf_len);
    write_double_array(f, "RX_NOISY", rx_noisy, buf_len);
    write_int_array(f, "SIG_SHORT", sig_short, len_short);
    write_int_array(f, "SIG_MID", sig_mid, len_mid);
    write_int_array(f, "SIG_LONG", sig_long, len_long);
    fclose(f);
}

static void print_bits(const int bits[], int len) {
    for (int i = 0; i < len; i++) {
        printf("%d", bits[i]);
    }
}

int main(void) {
    srand((unsigned int)time(NULL));

    const char *name = TARGET_TEXT;
    int data_bits[MAX_BITS] = {0};
    int crc_bits[CRC_LEN] = {0};
    int payload_bits[MAX_BITS] = {0};
    int gold_bits[GOLD_LEN] = {0};
    int tx_frame[MAX_BITS] = {0};
    int tx_samples[MAX_SAMPLES] = {0};
    int signal_buf[MAX_SAMPLES] = {0};
    double noise_buf[MAX_SAMPLES] = {0};
    double noisy_signal[MAX_SAMPLES] = {0};
    double trimmed_signal[MAX_SAMPLES] = {0};
    int rx_bits[MAX_BITS] = {0};
    int rx_payload[MAX_BITS] = {0};
    int crc_remainder[CRC_LEN] = {0};
    char decoded_text[MAX_TEXT_LEN] = {0};

    // --- 1. Формирование передаваемого сигнала ---
    int L = encode_ascii_7bit(name, data_bits);
    compute_crc7(data_bits, L, crc_bits);
    int payload_len = append_crc(data_bits, L, crc_bits, payload_bits);
    generate_gold_sequence(GOLD_SEED_X, GOLD_SEED_Y, gold_bits);
    int total_bits = build_sync_frame(gold_bits, GOLD_LEN, payload_bits, payload_len, tx_frame);
    int sig_len = bits_to_samples(tx_frame, total_bits, SAMPLES_PER_BIT, tx_samples);

    // --- 2. Ввод параметров канала и моделирование передачи ---
    int start_sample = 0;
    printf("Введите стартовый отсчет (0 .. %d): ", sig_len);
    if (scanf("%d", &start_sample) != 1 || start_sample < 0 || start_sample > sig_len) {
        printf("Ошибка: стартовый отсчет должен быть в диапазоне [0 .. %d].\n", sig_len);
        return 1;
    }

    float sigma_in = 0.0f;
    printf("Введите СКО шума sigma (>= 0): ");
    if (scanf("%f", &sigma_in) != 1 || sigma_in < 0.0f) {
        printf("Ошибка: некорректное значение sigma.\n");
        return 1;
    }
    double sigma = (double)sigma_in;

    int buf_len = insert_into_double_buffer(tx_samples, sig_len, start_sample, signal_buf);
    add_awgn_noise(signal_buf, buf_len, sigma, noise_buf, noisy_signal);

    // --- 3. Прием, демодуляция, проверка CRC и декодирование ---
    int trimmed_len = 0;
    int sync_start = correlation_receiver(noisy_signal, buf_len, gold_bits, GOLD_LEN,
                                          SAMPLES_PER_BIT, trimmed_signal, &trimmed_len);

    int decoded_bits = demodulate_bits(trimmed_signal, trimmed_len,
                                       SAMPLES_PER_BIT, total_bits, rx_bits);

    int rx_payload_len = strip_sync_bits(rx_bits, decoded_bits, GOLD_LEN, rx_payload);
    int crc_ok = verify_crc7(rx_payload, L, crc_remainder);
    if (crc_ok) {
        decode_ascii_7bit(rx_payload, L, decoded_text);
    }

    // --- 4. Сигналы с измененной длительностью символа для спектров ---
    int n_short = SAMPLES_PER_BIT / 2;
    int n_long  = SAMPLES_PER_BIT * 2;
    int sig_short[MAX_SAMPLES] = {0};
    int sig_long[MAX_SAMPLES]  = {0};
    int len_short = bits_to_samples(tx_frame, total_bits, n_short, sig_short);
    int len_long  = bits_to_samples(tx_frame, total_bits, n_long, sig_long);

    // --- 5. Вывод результатов в терминал ---
    printf("\n=== Результаты моделирования (Вариант 24) ===\n");
    printf("Исходный текст:         \"%s\" (L = %d бит)\n", name, L);
    printf("Вычисленный CRC (%d бит): ", CRC_LEN);
    print_bits(crc_bits, CRC_LEN);
    printf("\nКод Голда (%d бит):      ", GOLD_LEN);
    print_bits(gold_bits, GOLD_LEN);
    printf("\nКадр:                   %d бит -> %d отсчетов (N = %d), буфер = %d отсчетов\n",
           total_bits, sig_len, SAMPLES_PER_BIT, buf_len);
    printf("Синхронизация (п. 8):   найден старт = %d (задан = %d)\n", sync_start, start_sample);
    printf("Демодуляция (п. 9–10):  принято %d бит, после удаления Голда = %d бит\n",
           decoded_bits, rx_payload_len);
    printf("Проверка CRC (п. 11):   остаток = ");
    print_bits(crc_remainder, CRC_LEN);
    printf(" -> %s\n", crc_ok ? "ошибок нет" : "ОБНАРУЖЕНА ОШИБКА");
    if (crc_ok) {
        printf("Декодирование (п. 12):  \"%s\"\n", decoded_text);
    } else {
        printf("Декодирование (п. 12):  отменено из-за ошибки CRC\n");
    }

    // --- 6. Сохранение всех файлов с данными для графиков MATLAB ---
    save_step2_file("rgr_step2.txt", name, data_bits, L);
    save_step3_file("rgr_step3.txt", name, L, CRC_LEN, crc_bits, payload_bits, payload_len);
    save_step4_file("rgr_step4.txt", name, GOLD_LEN, L, CRC_LEN, total_bits, gold_bits, tx_frame);
    save_step5_file("rgr_step5.txt", name, GOLD_LEN, L, CRC_LEN, total_bits, SAMPLES_PER_BIT, sig_len, tx_samples);
    save_step6_file("rgr_step6.txt", name, GOLD_LEN, L, CRC_LEN, SAMPLES_PER_BIT, sig_len, start_sample, buf_len, signal_buf);
    save_step7_file("rgr_step7.txt", name, GOLD_LEN, L, CRC_LEN, SAMPLES_PER_BIT, sig_len, start_sample, buf_len, sigma, signal_buf, noisy_signal);
    save_step13_file("rgr_step13.txt", sigma, buf_len, signal_buf, noisy_signal,
                     n_short, len_short, sig_short,
                     SAMPLES_PER_BIT, sig_len, tx_samples,
                     n_long, len_long, sig_long);

    printf("Экспорт для MATLAB:     rgr_step2..7.txt, rgr_step13.txt созданы\n");
    return 0;
}

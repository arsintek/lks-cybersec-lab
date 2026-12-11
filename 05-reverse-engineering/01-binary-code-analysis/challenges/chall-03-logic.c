/*
 * Tantangan 3: Analisis Logika Kode C & Operasi XOR
 * Baca kode sumber ini, rekonstruksi teks asli dari array 'encoded'
 * dengan membalik operasi XOR 0x2A, lalu uji hasilnya ke biner ./chall-03-logic
 */
#include <stdio.h>
#include <string.h>

int main(void) {
    const unsigned char encoded[] = { 0x6b, 0x78, 0x79, 0x63, 0x64, 0x7e, 0x6f, 0x61, 0x51, 0x48, 0x4b, 0x49, 0x4b, 0x75, 0x46, 0x45, 0x4d, 0x43, 0x41, 0x4b, 0x75, 0x49, 0x75, 0x52, 0x45, 0x58, 0x75, 0x58, 0x4f, 0x41, 0x45, 0x44, 0x59, 0x5e, 0x58, 0x5f, 0x41, 0x59, 0x43, 0x57 };
    const size_t len = sizeof(encoded);
    char input[128];

    printf("=== CHECKER LOGIKA C (TANTANGAN 3) ===\n");
    printf("Masukkan Flag 3: ");
    if (!fgets(input, sizeof(input), stdin)) return 1;
    input[strcspn(input, "\r\n")] = 0;

    if (strlen(input) != len) {
        printf("[GAGAL] Panjang tidak sesuai (butuh %zu karakter).\n", len);
        return 1;
    }

    for (size_t i = 0; i < len; i++) {
        if (((unsigned char)input[i] ^ 0x2A) != encoded[i]) {
            printf("[GAGAL] Karakter pada indeks %zu belum tepat.\n", i);
            return 1;
        }
    }

    printf("[OK] SEMPURNA! Flag 3 valid!\n");
    return 0;
}

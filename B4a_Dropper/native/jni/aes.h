/* Minimal AES-256-CBC — public domain style compact impl for loader only */
#ifndef CORE_AES_H
#define CORE_AES_H
#include <stdint.h>
#include <stddef.h>

#define AES_BLOCKLEN 16

typedef struct {
    uint32_t roundkey[60];
    int nr;
} aes_ctx;

void aes_key_expand(aes_ctx *ctx, const uint8_t *key, int keylen_bits);
void aes_decrypt_cbc(aes_ctx *ctx, uint8_t *data, size_t len, const uint8_t iv[16]);

#endif

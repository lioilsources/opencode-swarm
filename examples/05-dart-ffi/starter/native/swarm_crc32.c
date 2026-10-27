// CRC-32 (IEEE 802.3, reflected, poly 0xEDB88320) — same result as zlib's crc32().
#include <stddef.h>
#include <stdint.h>

static uint32_t table[256];
static int table_ready = 0;

static void init_table(void) {
    for (uint32_t i = 0; i < 256; i++) {
        uint32_t c = i;
        for (int k = 0; k < 8; k++) c = (c & 1) ? 0xEDB88320u ^ (c >> 1) : c >> 1;
        table[i] = c;
    }
    table_ready = 1;
}

/// Continue a CRC: pass 0 as `crc` for a fresh checksum.
uint32_t swarm_crc32_update(uint32_t crc, const uint8_t *data, size_t len) {
    if (!table_ready) init_table();
    crc = ~crc;
    for (size_t i = 0; i < len; i++) crc = table[(crc ^ data[i]) & 0xFFu] ^ (crc >> 8);
    return ~crc;
}

/// Library version, e.g. 1.
int32_t swarm_crc32_version(void) { return 1; }

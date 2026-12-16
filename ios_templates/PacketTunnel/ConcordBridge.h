#ifndef ConcordBridge_h
#define ConcordBridge_h

#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

typedef void (*ConcordCallback)(void *context);
typedef bool (*ConcordDeliver)(void *context, const uint8_t *data, size_t len);

int32_t concord_start(ConcordCallback on_thread_start, void *context);
uint64_t concord_open_callback(ConcordDeliver deliver, void *context, ConcordCallback release);
int32_t concord_send(uint64_t session, const uint8_t *data, size_t len);
void concord_close(uint64_t session);
uint64_t concord_adopt_fd(int32_t fd);

#ifdef __cplusplus
}
#endif

#endif /* ConcordBridge_h */

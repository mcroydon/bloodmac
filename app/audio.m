#import <AudioToolbox/AudioToolbox.h>
#import <pthread.h>
#import <stdint.h>
#import <string.h>

#define BLOODMAC_AUDIO_RING 16384
#define BLOODMAC_AUDIO_MASK (BLOODMAC_AUDIO_RING - 1)
#define BLOODMAC_AUDIO_BUFS 3
#define BLOODMAC_AUDIO_CHUNK 512

static pthread_mutex_t g_audio_lock = PTHREAD_MUTEX_INITIALIZER;
static uint8_t g_ring[BLOODMAC_AUDIO_RING];
static uint32_t g_read_pos = 0;
static uint32_t g_write_pos = 0;
static AudioQueueRef g_queue = NULL;
static AudioQueueBufferRef g_bufs[BLOODMAC_AUDIO_BUFS];
static int g_started = 0;

static void bloodmac_audio_callback(void *user, AudioQueueRef queue, AudioQueueBufferRef buf) {
    (void)user;
    uint8_t *dst = (uint8_t *)buf->mAudioData;
    uint32_t cap = buf->mAudioDataBytesCapacity;
    pthread_mutex_lock(&g_audio_lock);
    uint32_t avail = g_write_pos - g_read_pos;
    uint32_t take = avail < cap ? avail : cap;
    for (uint32_t i = 0; i < take; i++) {
        dst[i] = g_ring[(g_read_pos + i) & BLOODMAC_AUDIO_MASK];
    }
    g_read_pos += take;
    pthread_mutex_unlock(&g_audio_lock);
    if (take < cap) {
        memset(dst + take, 0x80, cap - take);
    }
    buf->mAudioDataByteSize = cap;
    AudioQueueEnqueueBuffer(queue, buf, 0, NULL);
}

static void bloodmac_audio_init(void) {
    if (g_started) return;
    AudioStreamBasicDescription fmt;
    memset(&fmt, 0, sizeof(fmt));
    fmt.mSampleRate = 22255.0;
    fmt.mFormatID = kAudioFormatLinearPCM;
    fmt.mFormatFlags = kAudioFormatFlagIsPacked;
    fmt.mBytesPerPacket = 1;
    fmt.mFramesPerPacket = 1;
    fmt.mBytesPerFrame = 1;
    fmt.mChannelsPerFrame = 1;
    fmt.mBitsPerChannel = 8;
    if (AudioQueueNewOutput(&fmt, bloodmac_audio_callback, NULL, NULL, NULL, 0, &g_queue) != noErr) {
        g_queue = NULL;
        return;
    }
    for (int i = 0; i < BLOODMAC_AUDIO_BUFS; i++) {
        if (AudioQueueAllocateBuffer(g_queue, BLOODMAC_AUDIO_CHUNK, &g_bufs[i]) != noErr) {
            AudioQueueDispose(g_queue, true);
            g_queue = NULL;
            return;
        }
        memset(g_bufs[i]->mAudioData, 0x80, BLOODMAC_AUDIO_CHUNK);
        g_bufs[i]->mAudioDataByteSize = BLOODMAC_AUDIO_CHUNK;
        AudioQueueEnqueueBuffer(g_queue, g_bufs[i], 0, NULL);
    }
    if (AudioQueueStart(g_queue, NULL) != noErr) {
        AudioQueueDispose(g_queue, true);
        g_queue = NULL;
        return;
    }
    g_started = 1;
}

void bloodmac_audio_push8(uint64_t packed, uint64_t count) {
    if (count == 0 || count > 8) return;
    if (!g_started) bloodmac_audio_init();
    if (!g_started) return;
    pthread_mutex_lock(&g_audio_lock);
    uint32_t used = g_write_pos - g_read_pos;
    if (used + (uint32_t)count > BLOODMAC_AUDIO_RING) {
        // Drop oldest samples if host stalls to keep audio latency bounded.
        g_read_pos = g_write_pos - (BLOODMAC_AUDIO_RING - (uint32_t)count);
    }
    for (uint64_t i = 0; i < count; i++) {
        g_ring[g_write_pos & BLOODMAC_AUDIO_MASK] = (uint8_t)((packed >> (i * 8)) & 0xff);
        g_write_pos++;
    }
    pthread_mutex_unlock(&g_audio_lock);
}

void bloodmac_audio_close(void) {
    if (!g_started) return;
    g_started = 0;
    if (g_queue != NULL) {
        AudioQueueStop(g_queue, true);
        AudioQueueDispose(g_queue, true);
        g_queue = NULL;
    }
    pthread_mutex_lock(&g_audio_lock);
    g_read_pos = 0;
    g_write_pos = 0;
    pthread_mutex_unlock(&g_audio_lock);
}

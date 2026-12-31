#import <AudioToolbox/AudioToolbox.h>
#import <pthread.h>
#import <stdint.h>
#import <string.h>

// 16-bit signed stereo 44.1 kHz CoreAudio output ring (32768 stereo frames = ~0.74s cap).
#define BLOODMAC_AUDIO_FRAMES 32768
#define BLOODMAC_AUDIO_MASK   (BLOODMAC_AUDIO_FRAMES - 1)
#define BLOODMAC_AUDIO_BUFS   3
#define BLOODMAC_AUDIO_CHUNK  2048 // 512 stereo frames = ~11.6 ms

static pthread_mutex_t g_audio_lock = PTHREAD_MUTEX_INITIALIZER;
static uint32_t g_ring[BLOODMAC_AUDIO_FRAMES]; // low 16 = L (int16), high 16 = R (int16)
static uint32_t g_read_pos = 0;
static uint32_t g_write_pos = 0;
static int16_t g_last_mono = 0;
static AudioQueueRef g_queue = NULL;
static AudioQueueBufferRef g_bufs[BLOODMAC_AUDIO_BUFS];
static int g_started = 0;

static void bloodmac_audio_callback(void *user, AudioQueueRef queue, AudioQueueBufferRef buf) {
    (void)user;
    uint32_t *dst = (uint32_t *)buf->mAudioData;
    uint32_t cap_frames = buf->mAudioDataBytesCapacity / 4;
    pthread_mutex_lock(&g_audio_lock);
    uint32_t avail = g_write_pos - g_read_pos;
    uint32_t take = avail < cap_frames ? avail : cap_frames;
    for (uint32_t i = 0; i < take; i++) {
        dst[i] = g_ring[(g_read_pos + i) & BLOODMAC_AUDIO_MASK];
    }
    g_read_pos += take;
    pthread_mutex_unlock(&g_audio_lock);
    if (take < cap_frames) {
        memset(dst + take, 0, (cap_frames - take) * 4);
    }
    buf->mAudioDataByteSize = cap_frames * 4;
    AudioQueueEnqueueBuffer(queue, buf, 0, NULL);
}

static void bloodmac_audio_init(void) {
    if (g_started) return;
    AudioStreamBasicDescription fmt;
    memset(&fmt, 0, sizeof(fmt));
    fmt.mSampleRate = 44100.0;
    fmt.mFormatID = kAudioFormatLinearPCM;
    fmt.mFormatFlags = kAudioFormatFlagIsSignedInteger | kAudioFormatFlagIsPacked;
    fmt.mBytesPerPacket = 4;
    fmt.mFramesPerPacket = 1;
    fmt.mBytesPerFrame = 4;
    fmt.mChannelsPerFrame = 2;
    fmt.mBitsPerChannel = 16;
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
        memset(g_bufs[i]->mAudioData, 0, BLOODMAC_AUDIO_CHUNK);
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

static inline void push_frame_locked(uint32_t lr) {
    if (g_write_pos - g_read_pos >= BLOODMAC_AUDIO_FRAMES) {
        g_read_pos = g_write_pos - (BLOODMAC_AUDIO_FRAMES - 1);
    }
    g_ring[g_write_pos & BLOODMAC_AUDIO_MASK] = lr;
    g_write_pos++;
}

// Push up to 8 unsigned 8-bit 22,255 Hz mono samples (Compact / 68k Macs),
// linearly upsampled 2x to signed 16-bit stereo 44.1 kHz.
void bloodmac_audio_push8(uint64_t packed, uint64_t count) {
    if (count == 0 || count > 8) return;
    if (!g_started) bloodmac_audio_init();
    if (!g_started) return;
    pthread_mutex_lock(&g_audio_lock);
    for (uint64_t i = 0; i < count; i++) {
        int32_t b = (int32_t)((packed >> (i * 8)) & 0xff);
        int16_t cur = (int16_t)((b - 128) << 8);
        int16_t mid = (int16_t)(((int32_t)g_last_mono + (int32_t)cur) >> 1);
        uint32_t u_mid = (uint16_t)mid;
        uint32_t u_cur = (uint16_t)cur;
        push_frame_locked(u_mid | (u_mid << 16));
        push_frame_locked(u_cur | (u_cur << 16));
        g_last_mono = cur;
    }
    pthread_mutex_unlock(&g_audio_lock);
}

// Push 1 or 2 native 16-bit signed stereo 44.1 kHz frames (PowerPC AWACS).
// Frame 0 is bits 0..31 (low 16 = L, high 16 = R); frame 1 is bits 32..63.
void bloodmac_audio_push16_stereo(uint64_t packed, uint64_t frames) {
    if (frames == 0 || frames > 2) return;
    if (!g_started) bloodmac_audio_init();
    if (!g_started) return;
    pthread_mutex_lock(&g_audio_lock);
    push_frame_locked((uint32_t)(packed & 0xffffffffULL));
    if (frames == 2) {
        push_frame_locked((uint32_t)(packed >> 32));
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
    g_last_mono = 0;
    pthread_mutex_unlock(&g_audio_lock);
}

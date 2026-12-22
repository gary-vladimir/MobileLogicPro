#ifndef _GNU_SOURCE
#define _GNU_SOURCE
#endif
#include <aaudio/AAudio.h>
#include <android/asset_manager_jni.h>
#include <errno.h>
#include <jni.h>
#include <linux/usbdevice_fs.h>
#include <poll.h>
#include <sched.h>
#include <stdlib.h>
#include <sys/ioctl.h>
#include <time.h>
#include <unistd.h>

static inline jstring java_string(JNIEnv *environment, const char *text) { return (*environment)->NewStringUTF(environment, text); }

static inline const char *string_open(JNIEnv *environment, jstring text) { return (*environment)->GetStringUTFChars(environment, text, NULL); }
static inline void string_close(JNIEnv *environment, jstring text, const char *characters) { (*environment)->ReleaseStringUTFChars(environment, text, characters); }

static inline void write_doubles(JNIEnv *environment, jdoubleArray target, const double *values, int count) { (*environment)->SetDoubleArrayRegion(environment, target, 0, count, values); }
static inline void write_shorts(JNIEnv *environment, jshortArray target, int start, const short *values, int count) { (*environment)->SetShortArrayRegion(environment, target, start, count, values); }

// Swift cannot call ioctl or the CPU_SET macros, and cannot see the packet array at the end of usbdevfs_urb.

static inline void pin_to_cores(int mask) {
    cpu_set_t set;
    CPU_ZERO(&set);
    for (int i = 0; i < 8; i++) if (mask & (1 << i)) CPU_SET(i, &set);
    sched_setaffinity(0, sizeof set, &set);
}

static inline int current_core(void) { return sched_getcpu(); }

/// Takes the interface from the sound driver of the phone. Every usb function returns 0 or more, or a negative errno.
static inline int usb_claim(int fd, unsigned interface) {
    struct usbdevfs_disconnect_claim claim = { .interface = interface };
    return ioctl(fd, USBDEVFS_DISCONNECT_CLAIM, &claim) < 0 ? -errno : 0;
}

/// Gives the interface back to the sound driver of the phone.
static inline void usb_release(int fd, unsigned interface) {
    ioctl(fd, USBDEVFS_RELEASEINTERFACE, &interface);
    struct usbdevfs_ioctl connect = { .ifno = (int)interface, .ioctl_code = USBDEVFS_CONNECT };
    ioctl(fd, USBDEVFS_IOCTL, &connect);
}

static inline int usb_alternate(int fd, unsigned interface, unsigned setting) {
    struct usbdevfs_setinterface set = { interface, setting };
    return ioctl(fd, USBDEVFS_SETINTERFACE, &set) < 0 ? -errno : 0;
}

static inline int usb_control(int fd, int type, int request, int value, int index, void *data, int length) {
    struct usbdevfs_ctrltransfer transfer = { (__u8)type, (__u8)request, (__u16)value, (__u16)index, (__u16)length, 1000, data };
    int result = ioctl(fd, USBDEVFS_CONTROL, &transfer);
    return result < 0 ? -errno : result;
}

static inline struct usbdevfs_urb *urb_create(int endpoint, int packets, int bytes) {
    struct usbdevfs_urb *urb = calloc(1, sizeof *urb + packets * sizeof(struct usbdevfs_iso_packet_desc));
    urb->type = USBDEVFS_URB_TYPE_ISO;
    urb->flags = USBDEVFS_URB_ISO_ASAP;
    urb->endpoint = (unsigned char)endpoint;
    urb->number_of_packets = packets;
    urb->buffer = calloc(1, bytes);
    return urb;
}

static inline void urb_free(struct usbdevfs_urb *urb) {
    free(urb->buffer);
    free(urb);
}

static inline struct usbdevfs_iso_packet_desc *urb_packets(struct usbdevfs_urb *urb) { return urb->iso_frame_desc; }

static inline int urb_submit(int fd, struct usbdevfs_urb *urb) {
    urb->buffer_length = 0;
    for (int i = 0; i < urb->number_of_packets; i++) urb->buffer_length += (int)urb->iso_frame_desc[i].length;
    return ioctl(fd, USBDEVFS_SUBMITURB, urb) < 0 ? -errno : 0;
}

static inline void urb_discard(int fd, struct usbdevfs_urb *urb) { ioctl(fd, USBDEVFS_DISCARDURB, urb); }

/// Waits for the next finished transfer. NULL after 100 ms without one, or when the interface is disconnected.
static inline struct usbdevfs_urb *urb_reap(int fd) {
    struct usbdevfs_urb *urb = NULL;
    if (ioctl(fd, USBDEVFS_REAPURBNDELAY, &urb) == 0) return urb;
    struct pollfd wait = { .fd = fd, .events = POLLOUT };
    poll(&wait, 1, 100);
    return ioctl(fd, USBDEVFS_REAPURBNDELAY, &urb) == 0 ? urb : NULL;
}

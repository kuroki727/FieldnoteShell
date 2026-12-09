#include <stdbool.h>
#include <stdio.h>
#include <wayland-server-core.h>
#include "session-lock.h"
#include "xdg-shell.h"

static struct wl_display *display;
static struct wl_event_source *confirmation;
static bool confirmed;
static bool released;

static int confirm(void *data) {
    confirmed = true;
    ext_session_lock_v1_send_locked(data);
    return 0;
}

static void destroy(struct wl_client *client, struct wl_resource *lock) {
    wl_resource_destroy(lock);
}

static void lock_destroyed(struct wl_resource *lock) {
    wl_event_source_remove(confirmation);
    wl_display_terminate(display);
}

static const struct ext_session_lock_v1_interface lock_impl = {
    .destroy = destroy,
};

static void request_lock(struct wl_client *client, struct wl_resource *manager, uint32_t id) {
    struct wl_resource *lock = wl_resource_create(client, &ext_session_lock_v1_interface, 1, id);
    if (!lock) {
        wl_client_post_no_memory(client);
        return;
    }
    wl_resource_set_implementation(lock, &lock_impl, NULL, lock_destroyed);
    confirmation = wl_event_loop_add_timer(wl_display_get_event_loop(display), confirm, lock);
    wl_event_source_timer_update(confirmation, 250);
}

static const struct ext_session_lock_manager_v1_interface manager_impl = {
    .destroy = destroy,
    .lock = request_lock,
};

static void bind_manager(struct wl_client *client, void *data, uint32_t version, uint32_t id) {
    struct wl_resource *manager = wl_resource_create(client, &ext_session_lock_manager_v1_interface, 1, id);
    if (!manager) {
        wl_client_post_no_memory(client);
        return;
    }
    wl_resource_set_implementation(manager, &manager_impl, NULL, NULL);
}

static void bind_shell(struct wl_client *client, void *data, uint32_t version, uint32_t id) {
    struct wl_resource *shell = wl_resource_create(client, &xdg_wm_base_interface, 1, id);
    if (!shell) {
        wl_client_post_no_memory(client);
        return;
    }
    static const struct xdg_wm_base_interface shell_impl = {.destroy = destroy};
    wl_resource_set_implementation(shell, &shell_impl, NULL, NULL);
}

static int end_test(void *data) {
    released = true;
    wl_display_terminate(display);
    return 0;
}

int main(void) {
    display = wl_display_create();
    if (!display || wl_display_add_socket(display, "fieldnote-lock-test") ||
        !wl_global_create(display, &ext_session_lock_manager_v1_interface, 1, NULL, bind_manager) ||
        !wl_global_create(display, &xdg_wm_base_interface, 1, NULL, bind_shell))
        return 1;

    // There are no outputs or input devices. Hold the connection open long
    // enough to detect an exit queued before the compositor confirms the lock.
    struct wl_event_source *deadline =
        wl_event_loop_add_timer(wl_display_get_event_loop(display), end_test, NULL);
    wl_event_source_timer_update(deadline, 2000);
    wl_display_run(display);
    wl_event_source_remove(deadline);
    wl_display_destroy_clients(display);
    wl_display_destroy(display);
    if (!confirmed || !released) {
        fputs("Locker did not survive delayed Wayland confirmation\n", stderr);
        return 1;
    }
}

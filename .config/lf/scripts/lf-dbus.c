#include <ctype.h>
#include <dbus/dbus.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static char *uri_to_path(const char *uri) {
  if (strncmp(uri, "file://", 7) != 0)
    return NULL;
  const char *in = strchr(uri + 7, '/');
  if (in == NULL)
    return NULL;
  char *path = malloc(strlen(in) + 1);
  if (path == NULL)
    return NULL;
  char *out = path;
  while (*in) {
    if (in[0] == '%' && isxdigit((unsigned char)in[1]) &&
        isxdigit((unsigned char)in[2])) {
      char hex[3] = {in[1], in[2], '\0'};
      *out++ = (char)strtol(hex, NULL, 16);
      in += 3;
    } else {
      *out++ = *in++;
    }
  }
  *out = '\0';
  return path;
}

static void show_items(DBusMessage *message) {
  DBusMessageIter iter;
  dbus_message_iter_init(message, &iter);
  DBusMessageIter array;
  dbus_message_iter_recurse(&iter, &array);
  while (dbus_message_iter_get_arg_type(&array) != DBUS_TYPE_INVALID) {
    const char *item;
    dbus_message_iter_get_basic(&array, &item);
    char *path = uri_to_path(item);
    if (path != NULL) {
      // passed through the environment so the shell never parses the path
      if (setenv("LF_DBUS_PATH", path, 1) == 0)
        system("$TERMINAL lf \"$LF_DBUS_PATH\" &");
      free(path);
    }
    dbus_message_iter_next(&array);
  }
}

static DBusHandlerResult message_handler(DBusConnection *connection,
                                         DBusMessage *message,
                                         void *user_data) {
  if (dbus_message_is_method_call(message, "org.freedesktop.FileManager1",
                                  "ShowItems")) {
    DBusMessage *reply = dbus_message_new_method_return(message);
    if (reply != NULL) {
      show_items(message);
      dbus_connection_send(connection, reply, NULL);
      dbus_message_unref(reply);
    } else {
      fprintf(stderr, "Error creating reply message\n");
      return DBUS_HANDLER_RESULT_NOT_YET_HANDLED;
    }
  }

  return DBUS_HANDLER_RESULT_HANDLED;
}

int main() {
  DBusConnection *connection = dbus_bus_get(DBUS_BUS_SESSION, NULL);
  if (connection == NULL) {
    fprintf(stderr, "Failed to connect to the D-Bus session bus\n");
    return 1;
  }

  dbus_bus_request_name(connection, "org.freedesktop.FileManager1",
                        DBUS_NAME_FLAG_REPLACE_EXISTING, NULL);

  dbus_connection_add_filter(connection, message_handler, NULL, NULL);
  while (dbus_connection_read_write_dispatch(connection, -1))
    ;

  return 0;
}

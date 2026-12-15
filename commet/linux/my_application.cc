#include "my_application.h"

#include <flutter_linux/flutter_linux.h>
#ifdef GDK_WINDOWING_X11
#include <gdk/gdkx.h>
#endif

#include "flutter/generated_plugin_registrant.h"

#include <filesystem> 
using namespace std;
using namespace std::filesystem;

struct _MyApplication {
  GtkApplication parent_instance;
  char** dart_entrypoint_arguments;
};

G_DEFINE_TYPE(MyApplication, my_application, GTK_TYPE_APPLICATION)

// Implements GApplication::activate.
static void my_application_activate(GApplication* application) {
  std::cerr << "Application activating\n";
  MyApplication* self = MY_APPLICATION(application);


  GList* windows = gtk_application_get_windows(GTK_APPLICATION(application));

  if (windows) {
    std::cerr << "Presenting window\n";
    gtk_window_present(GTK_WINDOW(windows->data));
    
    return;
  }

  std::cerr << "Creating window\n";
  GtkWindow* window =
      GTK_WINDOW(gtk_application_window_new(GTK_APPLICATION(application)));

  std::cerr << "Setting title\n";
  gtk_window_set_title(window, "commet");
  
  const string iconFilename = "assets/images/app_icon/app_icon_rounded.png";
  path execDir = canonical(read_symlink("/proc/self/exe")).parent_path();
  path iconPath = execDir / "data/flutter_assets" / iconFilename;
  gtk_window_set_icon_from_file(GTK_WINDOW(window), iconPath.c_str(), NULL);
  std::cerr << "Set icon\n";

  gtk_window_set_default_size(window, 1280, 720);
  gtk_widget_show(GTK_WIDGET(window));

  std::cerr << "Creaing project\n";
  g_autoptr(FlDartProject) project = fl_dart_project_new();
  fl_dart_project_set_enable_impeller(project, FALSE);
  fl_dart_project_set_dart_entrypoint_arguments(project, self->dart_entrypoint_arguments);

  std::cerr << "Creating view\n";
  FlView* view = fl_view_new(project);
std::cerr << "Showing view\n";
  gtk_widget_show(GTK_WIDGET(view));

  std::cerr << "adding container\n";
  gtk_container_add(GTK_CONTAINER(window), GTK_WIDGET(view));

  std::cerr << "Registering plugins\n";
  fl_register_plugins(FL_PLUGIN_REGISTRY(view));

  std::cerr << "Grabbing focus\n";
  gtk_widget_grab_focus(GTK_WIDGET(view));
}

// Implements GApplication::local_command_line.
static gboolean my_application_local_command_line(GApplication* application, gchar*** arguments, int* exit_status) {
  MyApplication* self = MY_APPLICATION(application);
  // Strip out the first argument as it is the binary name.
  self->dart_entrypoint_arguments = g_strdupv(*arguments + 1);

  g_autoptr(GError) error = nullptr;
  if (!g_application_register(application, nullptr, &error)) {
     g_warning("Failed to register: %s", error->message);
     *exit_status = 1;
     return TRUE;
  }

  g_application_activate(application);
  
  *exit_status = 0;

  return FALSE;
}

// Implements GObject::dispose.
static void my_application_dispose(GObject* object) {
  MyApplication* self = MY_APPLICATION(object);
  g_clear_pointer(&self->dart_entrypoint_arguments, g_strfreev);
  G_OBJECT_CLASS(my_application_parent_class)->dispose(object);
}

static void my_application_class_init(MyApplicationClass* klass) {
  G_APPLICATION_CLASS(klass)->activate = my_application_activate;
  G_APPLICATION_CLASS(klass)->local_command_line = my_application_local_command_line;
  G_OBJECT_CLASS(klass)->dispose = my_application_dispose;
}

static void my_application_init(MyApplication* self) {}

MyApplication* my_application_new() {

  std::cerr << "Creating application\n";
  // Set the program name to the application ID, which helps various systems
  // like GTK and desktop environments map this running application to its
  // corresponding .desktop file. This ensures better integration by allowing
  // the application to be recognized beyond its binary name.
  g_set_prgname(APPLICATION_ID);



  return MY_APPLICATION(g_object_new(my_application_get_type(),
                                     "application-id", APPLICATION_ID,
                                     "flags", G_APPLICATION_HANDLES_COMMAND_LINE | G_APPLICATION_HANDLES_OPEN,
                                     nullptr));
}

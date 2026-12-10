#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <flutter_windows.h>
#include <windows.h>

#include "flutter_window.h"
#include "utils.h"

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
  // Attach to console when present (e.g., 'flutter run') or create a
  // new console when running with a debugger.
  if (!::AttachConsole(ATTACH_PARENT_PROCESS) && ::IsDebuggerPresent()) {
    CreateAndAttachConsole();
  }

  // Initialize COM, so that it is available for use in the library and/or
  // plugins.
  ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);

  flutter::DartProject project(L"data");

  std::vector<std::string> command_line_arguments =
      GetCommandLineArguments();

  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  FlutterWindow window(project);
  RECT work{};
  if (!::SystemParametersInfo(SPI_GETWORKAREA, 0, &work, 0)) {
    work.left = 0;
    work.top = 0;
    work.right = 1280;
    work.bottom = 720;
  }
  const POINT origin_point{work.left, work.top};
  const HMONITOR monitor = ::MonitorFromPoint(origin_point, MONITOR_DEFAULTTONEAREST);
  const UINT dpi = FlutterDesktopGetDpiForMonitor(monitor);
  double scale = dpi / 96.0;
  if (scale < 1.0) {
    scale = 1.0;
  }
  // Keep a small gap above the taskbar. Sizing the frame to the exact
  // work area still lets the last row slip underneath it.
  const double logical_height = ((work.bottom - work.top) / scale) - 36.0;
  Win32Window::Point origin(static_cast<unsigned int>(work.left / scale),
                            static_cast<unsigned int>(work.top / scale));
  Win32Window::Size size(static_cast<unsigned int>((work.right - work.left) / scale),
                         static_cast<unsigned int>(logical_height > 480.0 ? logical_height : 480.0));
  if (!window.Create(L"NCSC Region I Supply Inventory", origin, size)) {
    return EXIT_FAILURE;
  }
  window.SetQuitOnClose(true);

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  ::CoUninitialize();
  return EXIT_SUCCESS;
}

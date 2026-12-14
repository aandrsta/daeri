#include <windows.h>
#include <string>

// Lightweight native Win32 launcher so the portable Windows distribution keeps
// only `daeri.exe` + `bin/` at its root while hiding all runtime DLLs in `bin/`.
int APIENTRY wWinMain(_In_ HINSTANCE, _In_opt_ HINSTANCE, _In_ LPWSTR cmd_line,
                      _In_ int show_command) {
  wchar_t self_path[MAX_PATH] = {0};
  DWORD len = ::GetModuleFileNameW(nullptr, self_path, MAX_PATH);
  if (len == 0 || len >= MAX_PATH) {
    return EXIT_FAILURE;
  }

  std::wstring dir(self_path, len);
  size_t sep = dir.find_last_of(L"\\/");
  if (sep != std::wstring::npos) {
    dir = dir.substr(0, sep);
  }

  std::wstring bin_dir = dir + L"\\bin";
  std::wstring target_exe = bin_dir + L"\\daeri.exe";

  std::wstring full_cmd = L"\"" + target_exe + L"\"";
  if (cmd_line != nullptr && cmd_line[0] != L'\0') {
    full_cmd += L" ";
    full_cmd += cmd_line;
  }

  STARTUPINFOW si{};
  si.cb = sizeof(si);
  si.dwFlags = STARTF_USESHOWWINDOW;
  si.wShowWindow = static_cast<WORD>(show_command);
  PROCESS_INFORMATION pi{};

  BOOL ok = ::CreateProcessW(
      target_exe.c_str(), &full_cmd[0], nullptr, nullptr, FALSE, 0, nullptr,
      bin_dir.c_str(), &si, &pi);
  if (!ok) {
    ::MessageBoxW(nullptr, L"Could not launch bin\\daeri.exe.", L"daeri",
                  MB_OK | MB_ICONERROR);
    return EXIT_FAILURE;
  }

  ::CloseHandle(pi.hThread);
  ::CloseHandle(pi.hProcess);
  return EXIT_SUCCESS;
}

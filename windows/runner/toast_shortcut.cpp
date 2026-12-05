#include "toast_shortcut.h"

#include <windows.h>
#include <propkey.h>
#include <propvarutil.h>
#include <shlobj.h>
#include <shobjidl.h>
#include <wrl/client.h>

#include <filesystem>
#include <string>

using Microsoft::WRL::ComPtr;

bool EnsureKirokuStartMenuShortcut() {
  PWSTR programs_path = nullptr;
  HRESULT result = SHGetKnownFolderPath(
      FOLDERID_Programs, KF_FLAG_CREATE, nullptr, &programs_path);
  if (FAILED(result)) {
    return false;
  }

  const std::filesystem::path programs_directory(programs_path);
  CoTaskMemFree(programs_path);

  const std::filesystem::path kiroku_directory =
      programs_directory / L"Kiroku";
  if (!CreateDirectoryW(kiroku_directory.c_str(), nullptr) &&
      GetLastError() != ERROR_ALREADY_EXISTS) {
    return false;
  }

  wchar_t executable[MAX_PATH];
  const DWORD executable_length =
      GetModuleFileNameW(nullptr, executable, MAX_PATH);
  if (executable_length == 0 || executable_length >= MAX_PATH) {
    return false;
  }

  const std::filesystem::path executable_path(
      std::wstring(executable, executable_length));
  const std::filesystem::path shortcut_path =
      kiroku_directory / L"Kiroku.lnk";

  ComPtr<IShellLinkW> shortcut;
  result = CoCreateInstance(CLSID_ShellLink, nullptr, CLSCTX_INPROC_SERVER,
                            IID_PPV_ARGS(shortcut.GetAddressOf()));
  if (FAILED(result) ||
      FAILED(shortcut->SetPath(executable_path.c_str())) ||
      FAILED(shortcut->SetWorkingDirectory(
          executable_path.parent_path().c_str())) ||
      FAILED(shortcut->SetDescription(L"Kiroku"))) {
    return false;
  }

  ComPtr<IPropertyStore> properties;
  result = shortcut.As(&properties);
  if (FAILED(result)) {
    return false;
  }

  PROPVARIANT app_user_model_id;
  PropVariantInit(&app_user_model_id);
  result = InitPropVariantFromString(L"com.kiroku.app", &app_user_model_id);
  if (SUCCEEDED(result)) {
    result = properties->SetValue(PKEY_AppUserModel_ID, app_user_model_id);
  }
  PropVariantClear(&app_user_model_id);
  if (FAILED(result) || FAILED(properties->Commit())) {
    return false;
  }

  ComPtr<IPersistFile> persisted_shortcut;
  result = shortcut.As(&persisted_shortcut);
  if (FAILED(result)) {
    return false;
  }
  return SUCCEEDED(persisted_shortcut->Save(shortcut_path.c_str(), TRUE));
}

cmake_minimum_required(VERSION 3.14)

set(PROJECT_NAME "vitaltrack_ppg")
project(${PROJECT_NAME} LANGUAGES NONE)

# The prebuilt core, copied next to the app's executable.
set(vitaltrack_ppg_bundled_libraries
  "${CMAKE_CURRENT_SOURCE_DIR}/lib/vitaltrack_ppg_core.dll"
  PARENT_SCOPE
)

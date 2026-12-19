cmake_minimum_required(VERSION 3.18)
project(core4f2601 C)

add_library(core4f2601 SHARED jni/core_decrypt.c jni/aes.c)
target_include_directories(core4f2601 PRIVATE jni)
find_library(log-lib log)
target_link_libraries(core4f2601 ${log-lib})
target_compile_options(core4f2601 PRIVATE -O2 -fvisibility=hidden)

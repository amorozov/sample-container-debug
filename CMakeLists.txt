cmake_minimum_required(VERSION 3.15)
project(sample-daemon C)

add_executable(sample-daemon sample-daemon.c)
target_compile_options(sample-daemon PRIVATE -Wall -Wextra -Wpedantic) 

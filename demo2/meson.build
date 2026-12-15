project(
    'demo2', 'cpp',
    default_options : ['cpp_std=c++20'],
    meson_version : '>=1.3.0',
    license : 'MIT-0',
    version : '0.1.0',
)

emilua_dep = dependency('emilua')
emilua_libc_service = dependency('emilua_libc_service')
emilua_main_dep = dependency('emilua_main')
emilua_qt6_dep = dependency('emilua_qt6')
emilua_easybox_dep = dependency('emilua_easybox')
qt6_dep = dependency('qt6', version : '>=6.5', modules: ['Qml', 'Quick'])

qt6 = import('qt6')

resources = qt6.compile_resources(
    sources : [
        'src/resources.qrc',
    ],
)

maingen = generator(
    find_program(emilua_dep.get_variable('emilua_genmain')),
    capture : true,
    output: '@BASENAME@.cpp',
    depfile: '@BASENAME@.d',
    arguments: ['@INPUT@/..', '@OUTPUT@', '@DEPFILE@'],
)

generated_mods_cpp = custom_target(
    'mods.cpp',
    command : [
        find_program(emilua_dep.get_variable('emilua_genmods')),
        'emilua_qt6',
        'emilua_easybox',
    ],
    capture : true,
    output: 'mods.cpp',
)

demo2_bin = executable(
    'demo2',
    maingen.process(meson.current_source_dir() / 'src' / 'init.lua'),
    generated_mods_cpp.to_list(),
    resources,
    dependencies : [
        emilua_libc_service,
        emilua_qt6_dep,
        emilua_dep,
        emilua_main_dep,
        emilua_easybox_dep,
        qt6_dep,
    ],
    implicit_include_directories : false,
    install : true,
)

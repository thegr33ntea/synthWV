cmake_minimum_required(VERSION 3.21)

project(synthWV VERSION 0.1 LANGUAGES CXX)


if(NOT CMAKE_BUILD_TYPE AND NOT CMAKE_CONFIGURATION_TYPES)
    set(CMAKE_BUILD_TYPE Release)
endif()

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(QT_QML_GENERATE_QMLLS_INI ON)

find_package(Qt6 6.8 REQUIRED COMPONENTS
    Quick Multimedia Concurrent Sql LinguistTools)

qt_standard_project_setup(REQUIRES 6.8)

# TagLib 1.x ships only a .pc file, 2.x ships both; pkg-config works with either
find_package(PkgConfig REQUIRED)
pkg_check_modules(TAGLIB REQUIRED IMPORTED_TARGET taglib>=1.12)

if (EXISTS "${CMAKE_CURRENT_LIST_DIR}/importedcontent/CMakeLists.txt")
    add_subdirectory(${CMAKE_CURRENT_LIST_DIR}/importedcontent)
endif()

qt_add_executable(appsynthWV main.cpp)

file(GLOB_RECURSE APP_RESOURCES CONFIGURE_DEPENDS
    RELATIVE ${CMAKE_CURRENT_SOURCE_DIR}
    "resources/*.svg"
    "resources/*.png"
)

qt_add_qml_module(appsynthWV
    URI synthWV
    QML_FILES
        Main.qml
        Preferences.qml
        SongList.qml
        Welcome.qml
        SideTabBar.qml
        AlbumDisplay.qml
        MusPlayerUI.qml
        FavouritesList.qml
        PlaylistDisplay.qml
        AlbumPage.qml
    SOURCES
        databasehandler.h
        databasehandler.cpp
    RESOURCES
        ${APP_RESOURCES}
        SOURCES scanner.h artprovider.cpp artprovider.h scanner.cpp
)

qt_add_translations(appsynthWV TS_FILES synthWV_fil_PH.ts)

set_target_properties(appsynthWV PROPERTIES
    OUTPUT_NAME "synthwv"
)

target_link_libraries(appsynthWV PRIVATE
    Qt6::Quick
    Qt6::Multimedia
    Qt6::Concurrent
    Qt6::Sql
    PkgConfig::TAGLIB
)

target_compile_definitions(appsynthWV PRIVATE $<$<CONFIG:Release>:QT_NO_DEBUG_OUTPUT>)

install(TARGETS appsynthWV
    BUNDLE DESTINATION .
    LIBRARY DESTINATION ${CMAKE_INSTALL_LIBDIR}
    RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR}
)
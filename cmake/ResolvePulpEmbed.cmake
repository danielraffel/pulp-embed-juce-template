# ResolvePulpEmbed.cmake — acquire the three inputs this template needs, in a
# way that works both against published release artifacts AND a local pre-release
# sibling checkout.
#
# Inputs resolved here:
#   1. The Pulp SDK           → find_package(Pulp) on CMAKE_PREFIX_PATH.
#   2. pulp-view-embed        → source (sibling dir or pinned git tag).
#   3. pulp-embed-juce        → source (sibling dir or pinned git tag); it brings
#                               in JUCE via FetchContent and add_subdirectory()s
#                               pulp-view-embed itself.
#
# Two modes, auto-selected (override with -DPULP_EMBED_ARTIFACTS=<mode>):
#
#   prebuilt  — Pulp SDK comes from a downloaded/unpacked SDK dev
#               tarball on CMAKE_PREFIX_PATH (the pulp release publishes a
#               find_package-able pulp-sdk-<platform>.tar.gz); pulp-view-embed
#               and pulp-embed-juce come from pinned, coordinated git tags
#               (v0.1.0). Nothing to check out by hand. This is the
#               "clone → build" promise. NOTE: the SDK tarball is a static-lib
#               dev SDK, not a code-signed/notarized app bundle — signing happens
#               when you package your own plugin, not here.
#
#   siblings  — pre-release / local-dev path. Uses sibling checkouts of
#               pulp-view-embed and pulp-embed-juce next to this repo (or the
#               explicit -DPULP_VIEW_EMBED_DIR / -DPULP_EMBED_JUCE_DIR paths),
#               and a locally built/installed Pulp SDK on CMAKE_PREFIX_PATH.
#
# Default: siblings when both sibling checkouts are found next to this repo,
# otherwise prebuilt.

include_guard(GLOBAL)
include(FetchContent)

# ── Coordinated release pins (bump these together at each release) ───────────
set(PULP_VIEW_EMBED_REPO "https://github.com/danielraffel/pulp-view-embed.git"
    CACHE STRING "pulp-view-embed git URL (prebuilt/FetchContent mode)")
set(PULP_EMBED_JUCE_REPO "https://github.com/danielraffel/pulp-embed-juce.git"
    CACHE STRING "pulp-embed-juce git URL (prebuilt/FetchContent mode)")
# Coordinated release refs. Bump both together at each release. v0.1.0 of
# both is the Pulp-UI version, which does not build against the Vellum SDK.
# These pin the Vellum-backed commits until both repos tag a release.
set(PULP_VIEW_EMBED_TAG "895394d13409ab9db8bdc2fd86dfabecd3f2f3dd" CACHE STRING "pulp-view-embed git ref")
set(PULP_EMBED_JUCE_TAG "02c81e5e1e807585cccb86ecb8ee813c01f27709" CACHE STRING "pulp-embed-juce git ref")

# Sibling-checkout locations (pre-release path). Default to ../<repo>.
get_filename_component(_parent "${CMAKE_CURRENT_SOURCE_DIR}/.." ABSOLUTE)
set(PULP_VIEW_EMBED_DIR "" CACHE PATH "Path to a pulp-view-embed checkout")
set(PULP_EMBED_JUCE_DIR "" CACHE PATH "Path to a pulp-embed-juce checkout")
set(PULP_VELLUM_SDK_DIR "" CACHE PATH
    "Path to the Vellum SDK used by the Vellum-backed pulp-view-embed port")

if(PULP_VELLUM_SDK_DIR)
    if(NOT EXISTS "${PULP_VELLUM_SDK_DIR}/include")
        message(FATAL_ERROR
            "PULP_VELLUM_SDK_DIR does not contain an include directory: "
            "${PULP_VELLUM_SDK_DIR}")
    endif()
    # The port consumes this cache variable. Keep it explicit so a clean clone
    # can switch from the current ABI adapter to the Vellum-backed checkout.
    set(VELLUM_SDK_DIR "${PULP_VELLUM_SDK_DIR}" CACHE PATH
        "Vellum SDK consumed by pulp-view-embed" FORCE)
    message(STATUS "pulp-embed-template: Vellum SDK = ${PULP_VELLUM_SDK_DIR}")
endif()

set(_default_view_embed "${_parent}/pulp-view-embed")
set(_default_embed_juce "${_parent}/pulp-embed-juce")

# ── Choose a mode ────────────────────────────────────────────────────────────
set(PULP_EMBED_ARTIFACTS "" CACHE STRING "Artifact source: prebuilt | siblings (auto if empty)")
set_property(CACHE PULP_EMBED_ARTIFACTS PROPERTY STRINGS "" "prebuilt" "siblings")

if(NOT PULP_EMBED_ARTIFACTS)
    if((PULP_VIEW_EMBED_DIR AND PULP_EMBED_JUCE_DIR)
       OR (EXISTS "${_default_view_embed}/CMakeLists.txt"
           AND EXISTS "${_default_embed_juce}/CMakeLists.txt"))
        set(PULP_EMBED_ARTIFACTS "siblings")
    else()
        set(PULP_EMBED_ARTIFACTS "prebuilt")
    endif()
endif()
message(STATUS "pulp-embed-template: artifact mode = ${PULP_EMBED_ARTIFACTS}")

# ── 1. Pulp SDK ──────────────────────────────────────────────────────────────
find_package(Pulp CONFIG QUIET)
if(NOT Pulp_FOUND)
    message(FATAL_ERROR
        "\n"
        "  The Pulp SDK was not found (find_package(Pulp) failed).\n"
        "\n"
        "  Point CMAKE_PREFIX_PATH at a Pulp SDK, one of:\n"
        "   - prebuilt: an unpacked SDK dev tarball from the pulp release\n"
        "       (github.com/Generous-Corp/pulp releases → pulp-sdk-darwin-arm64.tar.gz;\n"
        "        it unpacks to a pulp-sdk/ tree carrying lib/cmake/Pulp/PulpConfig.cmake)\n"
        "       curl -fSL <url>/pulp-sdk-darwin-arm64.tar.gz | tar xz\n"
        "       cmake -S . -B build -DCMAKE_PREFIX_PATH=$PWD/pulp-sdk\n"
        "   - local: a local Pulp build/install tree\n"
        "       cmake -S . -B build -DCMAKE_PREFIX_PATH=/path/to/pulp/build\n"
        "\n"
        "  See README.md → 'What builds today'.\n")
endif()

# find_package can succeed against an INCOMPLETE SDK (e.g. a partial/stale build
# tree found via CMake's user package registry) whose config references generated
# modules/targets that were never produced. Fail early here with guidance rather
# than deep inside pulp-view-embed (which links Pulp::render).
if(NOT TARGET Pulp::render OR NOT TARGET Pulp::view)
    message(FATAL_ERROR
        "\n"
        "  A Pulp package was located, but it is INCOMPLETE — core targets\n"
        "  (Pulp::render / Pulp::view) are missing. This usually means\n"
        "  CMAKE_PREFIX_PATH (or the CMake user package registry) points at a\n"
        "  partial/stale Pulp build tree.\n"
        "\n"
        "  Point CMAKE_PREFIX_PATH at a COMPLETE Pulp SDK:\n"
        "   - an unpacked pulp-sdk-<platform>.tar.gz dev tarball, or\n"
        "   - a fully built + generated local Pulp build/install tree\n"
        "     (build the Pulp SDK first: in the pulp repo,\n"
        "      cmake -S . -B build -DCMAKE_BUILD_TYPE=Release && cmake --build build).\n"
        "\n"
        "  Found Pulp at: ${Pulp_DIR}\n")
endif()

# ── 2 + 3. pulp-view-embed + pulp-embed-juce (source) ────────────────────────
# pulp-embed-juce's CMake add_subdirectory()s pulp-view-embed via
# PULP_VIEW_EMBED_DIR, so we only need to (a) make sure PULP_VIEW_EMBED_DIR points
# at a checkout, and (b) add pulp-embed-juce. We want only the `pulp_embed_juce`
# library target — turn its examples/tests/plugin off.
set(PULP_EMBED_JUCE_BUILD_EXAMPLE OFF CACHE BOOL "" FORCE)
set(PULP_EMBED_JUCE_BUILD_TESTS   OFF CACHE BOOL "" FORCE)
set(PULP_EMBED_JUCE_BUILD_PLUGIN  OFF CACHE BOOL "" FORCE)

if(PULP_EMBED_ARTIFACTS STREQUAL "siblings")
    if(NOT PULP_VIEW_EMBED_DIR)
        set(PULP_VIEW_EMBED_DIR "${_default_view_embed}" CACHE PATH "" FORCE)
    endif()
    if(NOT PULP_EMBED_JUCE_DIR)
        set(PULP_EMBED_JUCE_DIR "${_default_embed_juce}" CACHE PATH "" FORCE)
    endif()
    foreach(_p "${PULP_VIEW_EMBED_DIR}" "${PULP_EMBED_JUCE_DIR}")
        if(NOT EXISTS "${_p}/CMakeLists.txt")
            message(FATAL_ERROR
                "siblings mode: '${_p}' is not a checkout. Set -DPULP_VIEW_EMBED_DIR "
                "and -DPULP_EMBED_JUCE_DIR, or switch to -DPULP_EMBED_ARTIFACTS=prebuilt.")
        endif()
    endforeach()
    add_subdirectory("${PULP_EMBED_JUCE_DIR}" pulp-embed-juce-build)
else()
    # prebuilt: fetch coordinated pins. Populate view-embed's source (so
    # PULP_VIEW_EMBED_DIR resolves), then add pulp-embed-juce, which adds it.
    FetchContent_Declare(pulp_view_embed
        GIT_REPOSITORY "${PULP_VIEW_EMBED_REPO}" GIT_TAG "${PULP_VIEW_EMBED_TAG}"
        GIT_SHALLOW TRUE)
    FetchContent_Declare(pulp_embed_juce
        GIT_REPOSITORY "${PULP_EMBED_JUCE_REPO}" GIT_TAG "${PULP_EMBED_JUCE_TAG}"
        GIT_SHALLOW TRUE)

    FetchContent_GetProperties(pulp_view_embed)
    if(NOT pulp_view_embed_POPULATED)
        FetchContent_Populate(pulp_view_embed)
    endif()
    set(PULP_VIEW_EMBED_DIR "${pulp_view_embed_SOURCE_DIR}" CACHE PATH "" FORCE)

    FetchContent_GetProperties(pulp_embed_juce)
    if(NOT pulp_embed_juce_POPULATED)
        FetchContent_Populate(pulp_embed_juce)
    endif()
    add_subdirectory("${pulp_embed_juce_SOURCE_DIR}" pulp-embed-juce-build)
endif()

if(NOT TARGET pulp_embed_juce)
    message(FATAL_ERROR "pulp_embed_juce target was not defined after resolution.")
endif()

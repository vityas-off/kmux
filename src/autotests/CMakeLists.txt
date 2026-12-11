include(ECMAddTests)

if(HAVE_DBUS)
    ecm_add_test(AgentHooksTest.cpp LINK_LIBRARIES Qt::Test Qt::Core)
endif()

ecm_add_test(
    LocalActivationServerTest.cpp
    ../LocalActivationServer.cpp
    TEST_NAME LocalActivationServerTest
    LINK_LIBRARIES Qt::Test Qt::Core Qt::Network
)

ecm_add_test(
    KeyboardTranslatorTest.cpp
    LINK_LIBRARIES keyboardtranslator Qt::Test
)

if(NOT ${CMAKE_SYSTEM_NAME} MATCHES "Darwin" AND NOT WIN32)
    ecm_add_test(
        PartTest.cpp
        LINK_LIBRARIES konsoleprivate KF6::Parts KF6::Pty Qt::Test
    )
endif()

ecm_add_test(
    BookMarkTest.cpp
    LINK_LIBRARIES KF6::Bookmarks Qt::Test
)

ecm_add_test(
    ApplicationTest.cpp
    LINK_LIBRARIES konsoleapp konsoleprivate Qt::Test
)

ecm_add_test(
    ColorSchemeManagerTest.cpp
    LINK_LIBRARIES konsolecolorscheme konsoleprivate Qt::Test
)

ecm_add_test(
    ProjectWorkspaceModelTest.cpp
    LINK_LIBRARIES konsoleprivate Qt::Test
)

ecm_add_test(
    ProgramStatusTest.cpp
    LINK_LIBRARIES konsoleprivate Qt::Test
)

ecm_add_test(
    CodexUsageLimitTest.cpp
    LINK_LIBRARIES konsoleprivate Qt::Test
)

ecm_add_test(
    ProjectIconTest.cpp
    LINK_LIBRARIES konsoleprivate Qt::Test
)

ecm_add_test(
    ProjectIconDialogTest.cpp
    LINK_LIBRARIES konsoleprivate Qt::Test
)

ecm_add_tests(
    CharacterColorTest.cpp
    CharacterTest.cpp
    CharacterWidthTest.cpp
    LINK_LIBRARIES konsolecharacters Qt::Test
)

ecm_add_tests(
    HistoryTest.cpp
    HotSpotFilterTest.cpp
    ScreenTest.cpp
    SessionTest.cpp
    ShellCommandTest.cpp
    TerminalTest.cpp
    LINK_LIBRARIES konsoleprivate Qt::Test
)

ecm_add_test(
    ProcessInfoTest.cpp
    LINK_LIBRARIES konsoleprivate KF6::CoreAddons Qt::Test
)

ecm_add_test(
    ProfileTest.cpp
    LINK_LIBRARIES konsoleprivate KF6::ConfigGui KF6::I18n Qt::Test
)

ecm_add_test(
    TerminalCharacterDecoderTest.cpp
    LINK_LIBRARIES konsoledecoders konsolecharacters konsolecolorscheme Qt::Test
)

ecm_add_test(
    Vt102EmulationTest.cpp
    LINK_LIBRARIES konsoleprivate Qt::Multimedia Qt::Test
)

ecm_add_test(
    ContainerDetectorParsingTest.cpp
    LINK_LIBRARIES konsolecontainers Qt::Test
)

ecm_add_test(
    ContainerRegistryTest.cpp
    LINK_LIBRARIES konsolecontainers Qt::Test
)
target_include_directories(ContainerRegistryTest PRIVATE ${CMAKE_BINARY_DIR}/src)

if(NOT WIN32)
    ecm_add_test(
        PtyTest.cpp
        LINK_LIBRARIES konsoleprivate KF6::Pty Qt::Test
    )
endif()

ecm_add_test(
    TerminalInterfaceTest.cpp
    LINK_LIBRARIES konsoleprivate KF6::Parts Qt::Test
)
if (CMAKE_SYSTEM_NAME MATCHES "OpenBSD")
    target_link_libraries(TerminalInterfaceTest kvm)
endif()

ecm_add_test(
    ViewManagerTest.cpp
    LINK_LIBRARIES konsoleapp konsoleprivate Qt::Test
)

ecm_add_test(
    TerminalDisplayAccessibleTest.cpp
    LINK_LIBRARIES konsoleprivate konsolecolorscheme Qt::Test
)

# Many tests start the user's login shell. Give them a separate home directory
# so the shells neither read the developer's startup files nor share the
# developer's shell history: parallel tests kill shells that hold the zsh
# history lock, and the next shell then waits up to ten seconds before running
# its first command.
set(KMUX_TEST_HOME "${CMAKE_CURRENT_BINARY_DIR}/home")
file(MAKE_DIRECTORY "${KMUX_TEST_HOME}")
# zsh starts its new-user setup in a home directory without startup files.
file(TOUCH "${KMUX_TEST_HOME}/.zshrc")
get_directory_property(KMUX_TESTS TESTS)
set_tests_properties(${KMUX_TESTS} PROPERTIES ENVIRONMENT "HOME=${KMUX_TEST_HOME};ZDOTDIR=${KMUX_TEST_HOME}")

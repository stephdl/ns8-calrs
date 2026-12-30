*** Settings ***
Library    SSHLibrary
Resource    api.resource
Resource    calrs.resource

*** Test Cases ***
Check if calrs can be cloned
    ${output} =    Run task    cluster/clone-module
    ...    {"module":"${module_id}","node":1,"replace":false}
    Set Suite Variable    ${clone_id}    ${output}[module_id]

Check if the clone keeps the settings without Let's Encrypt
    ${config} =    Run task    module/${clone_id}/get-configuration    {}
    Should Be Equal    ${config}[host]    ${TEST_HOST}
    Should Be Equal    ${config}[admin_email]    ${ADMIN_EMAIL}
    Should Be Equal    ${config}[lets_encrypt]    ${FALSE}

Check if the clone is running
    ${rc} =    Execute Command
    ...    runagent -m ${clone_id} systemctl --user is-active calrs.service calrs-app.service
    ...    return_rc=True    return_stdout=False
    Should Be Equal As Integers    ${rc}  0

Check if the clone is removed correctly
    ${rc} =    Execute Command    remove-module --no-preserve ${clone_id}
    ...    return_rc=True  return_stdout=False
    Should Be Equal As Integers    ${rc}  0

*** Settings ***
Resource    k8s/kubectl.robot
Library     RPA.JSON


*** Keywords ***
Config Check Ready
    [Documentation]    Make sure the referenced Config is applied properly: Ready is True and was
    ...    observed for the current generation, so the latest spec has reached the device.
    [Arguments]    ${namespace}    ${object}

    ${rc}    ${output} =    kubectl get    -n ${namespace} configs.config.sdcio.dev -o=json ${object}
    Log    ${output}
    ${json} =    Convert string to JSON    ${output}
    Ready Condition Should Match Generation    ${json}

Config Check Not Ready
    [Documentation]    Make sure the referenced Config is NOT Ready (used to assert that a
    ...    device-rejected apply surfaces as a failure condition, not a silent success).
    [Arguments]    ${namespace}    ${object}

    ${rc}    ${output} =    kubectl get    -n ${namespace} configs.config.sdcio.dev -o=json ${object}
    Log    ${output}
    ${json} =    Convert string to JSON    ${output}
    ${status} =    Get values from JSON    ${json}    $.status.conditions[?(@.type=='Ready')].status
    Should be equal as strings    ${status}    ['False']

ConfigSet Check Ready
    [Documentation]    Make sure the referenced ConfigSet is applied properly: Ready is True for the
    ...    current generation and every generated per-target Config (<configset>-<target>) passes
    ...    Config Check Ready. The ConfigSet condition alone can report Ready while a child
    ...    Config is still being applied.
    [Arguments]    ${namespace}    ${object}

    ${rc}    ${output} =    kubectl get    -n ${namespace} configsets.config.sdcio.dev -o=json ${object}
    Log    ${output}
    ${json} =    Convert string to JSON    ${output}
    Ready Condition Should Match Generation    ${json}
    @{targets} =    Get values from JSON    ${json}    $.status.targets[*].name
    FOR    ${target}    IN    @{targets}
        Config Check Ready    ${namespace}    ${object}-${target}
    END

Ready Condition Should Match Generation
    [Documentation]    Fails unless the Ready condition is True and its observedGeneration equals
    ...    metadata.generation.
    [Arguments]    ${json}

    ${status} =    Get values from JSON    ${json}    $.status.conditions[?(@.type=='Ready')].status
    Should be equal as strings    ${status}    ['True']
    ${generation} =    Get value from JSON    ${json}    $.metadata.generation
    ${observed} =    Get values from JSON    ${json}    $.status.conditions[?(@.type=='Ready')].observedGeneration
    Should be equal as strings    ${observed}    [${generation}]
    ...    msg=Ready observed for generation ${observed}, current generation is ${generation}

Delete Config
    [Documentation]    Make sure the referenced Config is deleted properly.
    ...    ${timeout} bounds kubectl's finalizer wait (default 15m). Suites that best-effort
    ...    clean up Failed/Not-Ready fixtures should pass a shorter value so teardown cannot
    ...    stall for the full default when a colocated retry blocks IntentDelete.
    [Arguments]    ${namespace}    ${object}    ${timeout}=15m
    # Bounded wait: without --timeout, kubectl can block until API server / finalizers
    # complete (see e.g. intent4-sros teardown: validation errors holding finalizer).
    ${delete_opts}=    Set Variable    -n ${namespace} configs.config.sdcio.dev ${object} --timeout=${timeout}
    ${rc}    ${output} =    kubectl delete    ${delete_opts}
    Log    ${output}
    Should Be Equal As Integers    ${rc}    0
    RETURN    ${rc}    ${output}

Delete ConfigSet
    [Documentation]    Make sure the referenced ConfigSet is deleted properly
    [Arguments]    ${namespace}    ${object}    ${timeout}=15m
    # Same rationale as Delete Config: avoid unbounded kubectl wait on stuck finalizers.
    ${delete_opts}=    Set Variable    -n ${namespace} configsets.config.sdcio.dev ${object} --timeout=${timeout}
    ${rc}    ${output} =    kubectl delete    ${delete_opts}
    Log    ${output}
    Should Be Equal As Integers    ${rc}    0
    RETURN    ${rc}    ${output}

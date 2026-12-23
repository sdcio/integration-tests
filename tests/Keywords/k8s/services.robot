*** Settings ***
Resource    kubectl.robot


*** Keywords ***
Endpoints amount of Pods registered
    [Documentation]    Counts ready backends for a Service via EndpointSlices (v1 Endpoints is deprecated in Kubernetes 1.33+).
    [Arguments]    ${namespace}    ${service}    ${min-count-available}=1

    ${rc}    ${output} =     kubectl get    -n ${namespace} endpointslice -l kubernetes.io/service-name=${service} -o json | jq '[.items[].endpoints[]?] | length'

    ${result} =	    Convert To Integer    ${output}
    Should Be True    ${result} >= ${min-count-available}

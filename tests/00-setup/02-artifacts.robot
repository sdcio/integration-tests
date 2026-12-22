*** Settings ***
Resource            ../variables.robot
Resource            ../Keywords/k8s/kubectl.robot


*** Test Cases ***
Install CI keyring secret
    [Documentation]    config-server no longer ships a default config-keyring
    ...    Secret in its own deploy artifacts (by design, to force real
    ...    deployments to bring their own key material), so CI provisions its
    ...    own throwaway key. Before the artifacts: with the resolver or the
    ...    config snapshot service enabled, a controller without a keyring exits.
    kubectl apply     ./integration-tests/tests/00-setup/secret-config-keyring.yaml

Install SDCIO
    kubectl apply     ./config-server/artifacts/out/artifacts.yaml

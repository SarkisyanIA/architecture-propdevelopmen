openssl genrsa -out developer.key 2048
openssl genrsa -out tester.key 2048

openssl req -new -key developer.key -out developer.csr -subj "/CN=developer"
openssl req -new -key tester.key -out tester.csr -subj "/CN=tester"

cat <<EOF | kubectl apply -f -
apiVersion: certificates.k8s.io/v1
kind: CertificateSigningRequest
metadata:
  name: developer-csr
spec:
  request: $(cat developer.csr | base64 | tr -d '\n')
  signerName: kubernetes.io/kube-apiserver-client
  usages:
  - client auth
EOF

# И для tester
cat <<EOF | kubectl apply -f -
apiVersion: certificates.k8s.io/v1
kind: CertificateSigningRequest
metadata:
  name: tester-csr
spec:
  request: $(cat tester.csr | base64 | tr -d '\n')
  signerName: kubernetes.io/kube-apiserver-client
  usages:
  - client auth
EOF

kubectl certificate approve developer-csr
kubectl certificate approve tester-csr

kubectl get csr developer-csr -o jsonpath='{.status.certificate}' | base64 --decode > developer.crt
kubectl get csr tester-csr -o jsonpath='{.status.certificate}' | base64 --decode > tester.crt

kubectl config set-credentials developer --client-certificate=developer.crt --client-key=developer.key
kubectl config set-context developer-context --cluster=minikube --namespace=default --user=developer

kubectl config set-credentials tester --client-certificate=tester.crt --client-key=tester.key
kubectl config set-context tester-context --cluster=minikube --namespace=default --user=tester
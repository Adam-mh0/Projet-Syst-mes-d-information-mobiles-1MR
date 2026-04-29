# Problèmes rencontrés et corrections

Ce fichier explique les petits problèmes rencontrés pendant le montage du projet. C'est normal d'avoir ce genre de corrections dans un projet réseau.

---

## 1. Le conteneur `client` n'existe pas

Erreur :

```text
Error response from daemon: No such container: client
```

Cause :

> Le script `setup.sh` n'a pas encore été lancé, donc les conteneurs ne sont pas créés.

Correction :

```bash
sudo ./setup.sh
sudo docker ps
```

---

## 2. `setup.sh: command not found`

Cause :

> Le fichier `setup.sh` n'existe pas dans le dossier courant, ou bien on n'est pas dans le bon dossier.

Correction :

```bash
cd ~/nfv-docker-demo
ls -l
chmod +x setup.sh
sudo ./setup.sh
```

---

## 3. Module Python `netfilterqueue` introuvable

Erreur :

```text
ModuleNotFoundError: No module named 'netfilterqueue'
```

Cause :

> Le module a été installé pour l'utilisateur normal, mais le script est lancé avec `sudo`. Donc Python root ne le trouve pas.

Correction sur la machine Ubuntu :

```bash
sudo python3 -m pip install NetfilterQueue --break-system-packages
sudo python3 -c "from netfilterqueue import NetfilterQueue; print('OK')"
```

Mais dans notre projet, le plus important est de vérifier **à l'intérieur de r1** :

```bash
sudo docker exec r1 python3 -c "from netfilterqueue import NetfilterQueue; print('OK inside r1')"
```

---

## 4. Module Python `scapy` introuvable

Erreur :

```text
ModuleNotFoundError: No module named 'scapy'
```

Correction :

```bash
sudo apt install -y python3-scapy
sudo python3 -c "from scapy.all import IP; print('Scapy OK')"
```

Dans r1 :

```bash
sudo docker exec r1 python3 -c "from netfilterqueue import NetfilterQueue; from scapy.all import IP; print('OK inside r1')"
```

---

## 5. Le filtre HTTP ne bloque pas `facebook`

Symptôme :

```bash
sudo docker exec client curl -m 3 "http://10.0.2.10/?q=facebook"
```

La page passe encore, donc le filtre ne bloque pas.

Cause probable :

> L'ordre des règles iptables était mauvais. Les paquets HTTP établis passaient avant d'aller vers NetfilterQueue.

Correction :

```bash
sudo docker exec r1 iptables -F
sudo docker exec r1 iptables -P FORWARD DROP
sudo docker exec r1 iptables -A FORWARD -p tcp --dport 80 -j NFQUEUE --queue-num 1
sudo docker exec r1 iptables -A FORWARD -p udp --dport 53 -j NFQUEUE --queue-num 2
sudo docker exec r1 iptables -A FORWARD -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT
sudo docker exec r1 iptables -A FORWARD -p tcp --dport 5201 -j ACCEPT
sudo docker exec r1 iptables -A FORWARD -p icmp -j ACCEPT
```

Après correction :

```text
curl: (28) Operation timed out after 3022 milliseconds with 0 bytes received
```

---

## 6. Le script Python semble bloqué

Quand on lance :

```bash
sudo ./nfv_functions.py
```

On voit :

```text
[NFV] HTTP filter running on queue 1
[NFV] DNS load balancer running on queue 2
```

Puis rien.

Ce n'est pas une erreur. Le programme attend les paquets réseau. Pour l'arrêter :

```text
CTRL + C
```

Dans le vrai projet, il faut le lancer dans `r1` :

```bash
sudo docker exec r1 pkill -f nfv_functions.py
sudo docker cp nfv_functions.py r1:/root/nfv_functions.py
sudo docker exec r1 bash -c "nohup python3 /root/nfv_functions.py > /tmp/nfv.log 2>&1 &"
```

---

## 7. SDN : si le contrôleur n'est pas lancé

Si OVS est connecté au contrôleur mais que le contrôleur n'est pas actif, la communication peut ne pas marcher correctement.

Revenir au mode standalone :

```bash
sudo ./sdn/disable_sdn_controller.sh
```

Ou relancer le contrôleur :

```bash
sudo osken-manager sdn/sdn_controller.py
```

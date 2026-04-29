# Notes de présentation — version simple

Ce fichier est là pour expliquer le projet avec des mots simples, comme pendant la soutenance.

## Comment expliquer le projet rapidement ?

On a fait un petit réseau virtuel sur Ubuntu. Au lieu d'utiliser des vrais routeurs et switches, on a utilisé Docker et Open vSwitch.

- Docker donne les machines : `client`, `r1`, `r2`, `srv1`, `srv2`.
- OVS connecte ces machines comme un switch.
- FRR fait le routage dynamique avec OSPF.
- `r1` fait aussi firewall, filtre HTTP, DNS load balancer et traffic control.
- La partie SDN a été ajoutée après, avec un contrôleur OpenFlow.

## Phrase simple pour le prof

> Au début on a présenté OVS, le firewall et le routage OSPF. Ensuite, après votre recommandation, on a ajouté une extension SDN avec un contrôleur OpenFlow pour montrer la séparation entre plan de données et plan de contrôle.

## Ce que je montre dans la démo

1. `docker ps` : les conteneurs sont actifs.
2. `ovs-vsctl show` : les switches virtuels existent.
3. `show ip ospf neighbor` : r1 et r2 sont voisins OSPF.
4. `ping` et `curl` : le client communique avec les serveurs.
5. `curl ?q=facebook` : le filtre HTTP bloque le mot interdit.
6. `dig app.local` : le DNS load balancer alterne entre deux serveurs.
7. `iperf3 + tc` : on limite la bande passante.
8. SDN : OVS est relié au contrôleur OpenFlow.

## Mini explication tunisienne/simple

Le client yeb3ath requête, OVS ywaselha lel routeur, `r1` ychouf chnowa fama :

- ken traffic normal → ykhalih y3addi ;
- ken fama mot interdit → yblockih ;
- ken DNS `app.local` → yjawbou b IP mta3 `srv1` wala `srv2` ;
- ken traffic kbir → `tc` ynajem yna9es débit.

Après, `r2` ywassel lel serveur.

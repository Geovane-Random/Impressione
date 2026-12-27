# Política de Privacidade — Impressione

Última atualização: 26 de dezembro de 2026

## Responsável e contato

O responsável pelo aplicativo Impressione é Geovane-Random. Para dúvidas ou solicitações sobre privacidade, escreva para geovanesousadasilva05@gmail.com.

## Resumo

O Impressione funciona principalmente na rede local. Não exige conta, não exibe anúncios e não usa ferramentas de análise ou rastreamento. O desenvolvedor não opera servidores que recebam arquivos, dados de dispositivos ou registros de uso do aplicativo.

## Dados tratados no dispositivo

- **Identificação de rede:** alias escolhido pelo usuário ou criado a partir do nome local do dispositivo, sistema operacional, versão do protocolo, porta e uma impressão digital estável derivada do nome do dispositivo, sistema operacional e horário de criação. Esses dados são usados para anunciar e identificar dispositivos na rede local. O endereço IP é usado para encontrar e conectar aos dispositivos.
- **Impressoras:** nomes e impressora padrão podem ser lidos do sistema operacional e enviados a outros dispositivos Impressione que consultem o servidor local.
- **Arquivos e impressão:** ao escolher, compartilhar, enviar ou receber um arquivo, o aplicativo processa seu conteúdo e metadados necessários, como nome, tamanho e tipo. As opções de impressão também podem acompanhar o envio. Arquivos compartilhados com o Impressione são copiados para o armazenamento privado do aplicativo.
- **Configurações:** preferências, como alias, impressora selecionada e opções de impressão, ficam em um arquivo local privado do aplicativo.
- **Registros de atividade:** o aplicativo mantém até 500 registros em memória e também os escreve na saída de depuração local do sistema. Eles podem conter nomes e caminhos de arquivos, alias, endereços IP e erros. Não são enviados ao desenvolvedor; os registros em memória são descartados quando o processo do app termina ou quando são limpos, e a retenção da saída de depuração depende do sistema operacional. Se o usuário copiar os registros, eles também passam pela área de transferência do sistema.

O aplicativo não solicita localização, contatos, câmera ou microfone. O acesso a arquivos e imagens ocorre para selecionar conteúdo que o usuário decide imprimir ou enviar.

## Rede local e compartilhamento

A descoberta usa anúncios UDP multicast e consultas aos dispositivos da sub-rede local enquanto o serviço está ativo. Os dispositivos encontrados podem trocar alias, sistema operacional, versão, impressão digital, porta e informações de impressoras.

Os arquivos são enviados diretamente ao dispositivo de destino selecionado pelo usuário ou recebidos pelo servidor local do Impressione. Essa comunicação usa HTTP na rede local, sem criptografia TLS de ponta a ponta. Use redes confiáveis e compartilhe apenas com dispositivos conhecidos. O destinatário passa a controlar a cópia recebida.

Ao imprimir, o arquivo é entregue ao serviço de impressão configurado no sistema operacional e, conforme a configuração do usuário, à impressora ou ao provedor de impressão. Esses componentes podem ter suas próprias práticas de privacidade.

## Compras no Google Play

O ícone dourado opcional é uma compra única processada pelo Google Play Billing. O Google processa a transação e os dados de pagamento; o Impressione recebe o resultado da compra para liberar o ícone e não recebe dados de cartão. A compra pode ser restaurada pela conta Google Play usada na transação. Consulte também a política de privacidade do Google: https://policies.google.com/privacy?hl=pt-BR.

## Armazenamento e exclusão

As configurações e cópias importadas pelo recurso “Compartilhar com” permanecem no armazenamento privado do aplicativo até que os dados do app sejam apagados ou o aplicativo seja desinstalado. Arquivos recebidos ficam no diretório temporário privado do aplicativo; a opção de excluí-los após a impressão controla a remoção automática depois de um envio bem-sucedido à fila de impressão. O sistema operacional também pode limpar arquivos temporários.

O Impressione não mantém conta nem cópia remota para excluir. Para remover dados locais, apague os arquivos disponíveis no dispositivo ou limpe os dados/desinstale o aplicativo nas configurações do Android. Cópias já enviadas a outros dispositivos ou serviços de impressão devem ser excluídas junto aos respectivos destinatários/provedores.

## Segurança e alterações

O aplicativo limita os arquivos e configurações ao armazenamento privado do sistema, mas a comunicação de rede local não é criptografada. Esta política pode ser atualizada quando o funcionamento do aplicativo mudar. A versão vigente será incluída no aplicativo e publicada no repositório do Impressione.


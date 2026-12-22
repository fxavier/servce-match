/// Caminhos de `/work/**` que só a própria feature usa (o dono do prefixo é
/// L4; `providerRequestPath` vive em `lib/app/route_paths.dart`).
library;

const providerInboxPath = '/work/inbox';
const providerProposalsPath = '/work/proposals';

const providerSendProposalRoutePattern = '/work/requests/:requestId/proposal';

String providerSendProposalPath(String requestId) =>
    '/work/requests/$requestId/proposal';

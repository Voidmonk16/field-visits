const outcomeLabels = [
  'Order placed',
  'Follow-up',
  'No order',
  'Shop closed',
  'Not interested',
];

const retryBase = Duration(seconds: 5);
const retryCap = Duration(minutes: 15);
const requestTimeout = Duration(seconds: 15);

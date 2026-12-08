import '../models/instrument.dart';

/// The fixed 10-stock universe. Order here is the Market tab's order.
const List<Instrument> kInstruments = [
  Instrument('RELIANCE', 'Reliance Industries', '1452.30'),
  Instrument('TCS', 'Tata Consultancy Services', '3168.45'),
  Instrument('INFY', 'Infosys', '1561.20'),
  Instrument('HDFCBANK', 'HDFC Bank', '998.65'),
  Instrument('ICICIBANK', 'ICICI Bank', '1384.10'),
  Instrument('SBIN', 'State Bank of India', '962.55'),
  Instrument('ITC', 'ITC', '406.80'),
  Instrument('LT', 'Larsen & Toubro', '4012.75'),
  Instrument('BHARTIARTL', 'Bharti Airtel', '2104.90'),
  Instrument('AXISBANK', 'Axis Bank', '1253.40'),
];

final Map<String, Instrument> _bySymbol = {
  for (final i in kInstruments) i.symbol: i,
};

Instrument? instrumentFor(String symbol) => _bySymbol[symbol];

bool isKnownSymbol(String symbol) => _bySymbol.containsKey(symbol);

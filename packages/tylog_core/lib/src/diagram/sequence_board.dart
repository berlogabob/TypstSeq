import '../board.dart';

typedef SeqMessage = ({String from, String to, String text, bool reply});
Board sequenceBoard(List<String> participants, List<SeqMessage> messages, {String id = 'sequence', String title = 'Sequence'}) => throw UnimplementedError();

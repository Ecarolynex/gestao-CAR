import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Centraliza o acesso aos dados no Firestore, sempre isolados por oficina
/// (usuário logado). Todos os repositórios usam OficinaContexto.colecao(...)
/// em vez de acessar o Firestore diretamente, garantindo que uma oficina
/// nunca veja os dados de outra.
class OficinaContexto {
  OficinaContexto._();

  static String get uid {
    final usuario = FirebaseAuth.instance.currentUser;
    if (usuario == null) {
      throw StateError('Nenhuma oficina logada.');
    }
    return usuario.uid;
  }

  static DocumentReference<Map<String, dynamic>> get documentoOficina =>
      FirebaseFirestore.instance.collection('oficinas').doc(uid);

  static CollectionReference<Map<String, dynamic>> colecao(String nome) {
    return documentoOficina.collection(nome);
  }
}

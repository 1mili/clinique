import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:asn1lib/asn1lib.dart';
import 'package:pointycastle/export.dart';

class EncryptionService {
  static String _bytesToBase64(List<int> bytes) =>
      base64Url.encode(bytes);

  static List<int> _base64ToBytes(String str) =>
      base64Url.decode(str);

  static Map<String, String> generateKeyPair() {
    final rng = FortunaRandom();
    rng.seed(
      KeyParameter(
        Uint8List.fromList(List<int>.generate(32, (_) => Random.secure().nextInt(256))),
      ),
    );

    final keyGen = RSAKeyGenerator()
      ..init(ParametersWithRandom(
        RSAKeyGeneratorParameters(BigInt.from(65537), 2048, 64),
        rng,
      ));

    final pair = keyGen.generateKeyPair();
    final pubKey = pair.publicKey as RSAPublicKey;
    final privKey = pair.privateKey as RSAPrivateKey;

    return {
      'public_key': _encodePublicKey(pubKey),
      'private_key': _encodePrivateKey(privKey),
    };
  }

  static String _encodePublicKey(RSAPublicKey key) {
    final algorithmSeq = ASN1Sequence()
      ..add(ASN1ObjectIdentifier.fromComponentString('1.2.840.113549.1.1.1'))
      ..add(ASN1Null());
    final pubKeyBits = _rsaPublicKeyToBytes(key);
    final pubKeyBitString = ASN1BitString(Uint8List.fromList(pubKeyBits));
    final topLevel = ASN1Sequence()
      ..add(algorithmSeq)
      ..add(pubKeyBitString);
    return _bytesToBase64(topLevel.encodedBytes);
  }

  static String _encodePrivateKey(RSAPrivateKey key) {
    final seq = ASN1Sequence()
      ..add(ASN1Integer(BigInt.zero))
      ..add(ASN1Integer(key.modulus!))
      ..add(ASN1Integer(key.publicExponent!))
      ..add(ASN1Integer(key.privateExponent!))
      ..add(ASN1Integer(key.p!))
      ..add(ASN1Integer(key.q!))
      ..add(ASN1Integer(key.privateExponent! % (key.p! - BigInt.one)))
      ..add(ASN1Integer(key.privateExponent! % (key.q! - BigInt.one)))
      ..add(ASN1Integer(key.q!.modInverse(key.p!)));
    return _bytesToBase64(seq.encodedBytes);
  }

  static List<int> _rsaPublicKeyToBytes(RSAPublicKey key) {
    final seq = ASN1Sequence()
      ..add(ASN1Integer(key.modulus!))
      ..add(ASN1Integer(key.publicExponent!));
    return seq.encodedBytes;
  }

  static String encrypt(String plainText, String publicKeyBase64) {
    final pubKey = _decodePublicKey(publicKeyBase64);
    final cipher = PKCS1Encoding(RSAEngine())
      ..init(true, PublicKeyParameter<RSAPublicKey>(pubKey));
    final input = utf8.encode(plainText);
    final maxLen = (pubKey.modulus!.bitLength / 8).floor() - 11;
    final buffer = BytesBuilder();
    for (var i = 0; i < input.length; i += maxLen) {
      final end = (i + maxLen < input.length) ? i + maxLen : input.length;
      buffer.add(cipher.process(Uint8List.fromList(input.sublist(i, end))));
    }
    return _bytesToBase64(buffer.toBytes());
  }

  static String decrypt(String cipherText, String privateKeyBase64) {
    final privKey = _decodePrivateKey(privateKeyBase64);
    final cipher = PKCS1Encoding(RSAEngine())
      ..init(false, PrivateKeyParameter<RSAPrivateKey>(privKey));
    final input = _base64ToBytes(cipherText);
    final blockSize = (privKey.modulus!.bitLength / 8).floor();
    final buffer = BytesBuilder();
    for (var i = 0; i < input.length; i += blockSize) {
      final end = (i + blockSize < input.length) ? i + blockSize : input.length;
      buffer.add(cipher.process(Uint8List.fromList(input.sublist(i, end))));
    }
    return utf8.decode(buffer.toBytes());
  }

  static RSAPublicKey _decodePublicKey(String base64) {
    final bytes = _base64ToBytes(base64);
    final parser = ASN1Parser(Uint8List.fromList(bytes));
    final topLevel = parser.nextObject() as ASN1Sequence;
    final bitString = topLevel.elements[1] as ASN1BitString;
    final keyParser = ASN1Parser(bitString.contentBytes());
    final keySeq = keyParser.nextObject() as ASN1Sequence;
    return RSAPublicKey(
      (keySeq.elements[0] as ASN1Integer).valueAsBigInteger,
      (keySeq.elements[1] as ASN1Integer).valueAsBigInteger,
    );
  }

  static RSAPrivateKey _decodePrivateKey(String base64) {
    final bytes = _base64ToBytes(base64);
    final parser = ASN1Parser(Uint8List.fromList(bytes));
    final seq = parser.nextObject() as ASN1Sequence;
    final elements = seq.elements;
    return RSAPrivateKey(
      (elements[1] as ASN1Integer).valueAsBigInteger,
      (elements[3] as ASN1Integer).valueAsBigInteger,
      (elements[4] as ASN1Integer).valueAsBigInteger,
      (elements[5] as ASN1Integer).valueAsBigInteger,
    );
  }
}

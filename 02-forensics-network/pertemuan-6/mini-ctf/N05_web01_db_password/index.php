<?php
// Halaman utama aplikasi toko internal web01
require __DIR__ . '/config.php';

$conn = @mysqli_connect($db_host, $db_user, $db_pass, $db_name);
if (!$conn) {
    http_response_code(500);
    die('Koneksi database gagal.');
}

$result = mysqli_query($conn, 'SELECT id, nama, harga FROM produk LIMIT 10');
?>
<!DOCTYPE html>
<html lang="id">
<head>
  <meta charset="utf-8">
  <title>Toko Internal web01</title>
</head>
<body>
  <h1>Toko Internal web01</h1>
  <p>Halaman utama aplikasi toko.</p>
</body>
</html>

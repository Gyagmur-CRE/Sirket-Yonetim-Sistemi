using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.Data;
using System.Drawing;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using System.Windows.Forms;
using Microsoft.Data.SqlClient;
namespace DÖNEM_ÖDEVİ
{
    public partial class Form1 : Form
    {
        // SQL Server bağlantı adresimiz
        SqlConnection baglanti = new SqlConnection("Server=.;Database=SirketYonetimDB;Trusted_Connection=True;Encrypt=False;");

        // Tabloyu dolduran fonksiyon
        void PersonelListesiGetir()
        {
            SqlCommand komut = new SqlCommand("sp_PersonelListele", baglanti);
            komut.CommandType = CommandType.StoredProcedure;
            SqlDataAdapter da = new SqlDataAdapter(komut);
            DataTable dt = new DataTable();
            da.Fill(dt);
            dataGridView1.DataSource = dt;
        }
        public Form1()
        {
            InitializeComponent();
            PersonelListesiGetir();
        }

        private void textMeslekID_TextChanged(object sender, EventArgs e)
        {

        }

        private void btnKaydet_Click(object sender, EventArgs e)
        {
            try
            {
                baglanti.Open();
                SqlCommand komut = new SqlCommand("sp_PersonelEkle", baglanti);
                komut.CommandType = CommandType.StoredProcedure;

                komut.Parameters.AddWithValue("@Ad", textAd.Text);
                komut.Parameters.AddWithValue("@Soyad", textSoyad.Text);
                komut.Parameters.AddWithValue("@Maas", Convert.ToDecimal(textMaas.Text));
                komut.Parameters.AddWithValue("@DeptID", Convert.ToInt32(textDeptID.Text));
                komut.Parameters.AddWithValue("@MeslekID", Convert.ToInt32(textMeslekID.Text));

                komut.ExecuteNonQuery();
                baglanti.Close();

                MessageBox.Show("Personel başarıyla eklendi!");
                PersonelListesiGetir(); // Tabloyu yeniler
            }
            catch (Exception ex)
            {
                baglanti.Close();
                MessageBox.Show("Hata oluştu: " + ex.Message);
            }

        }

        private void btnSil_Click(object sender, EventArgs e)
        {
            try
            {
                // Tablodan bir satır seçilmiş mi kontrol ediyoruz
                if (dataGridView1.CurrentRow != null)
                {
                    baglanti.Open();
                    SqlCommand komut = new SqlCommand("sp_PersonelSil", baglanti);
                    komut.CommandType = CommandType.StoredProcedure;

                    // Tabloda fareyle tıkladığın satırdaki "PersonelID" değerini çekip SQL'e gönderiyoruz
                    int secilenId = Convert.ToInt32(dataGridView1.CurrentRow.Cells["PersonelID"].Value);
                    komut.Parameters.AddWithValue("@ID", secilenId);

                    komut.ExecuteNonQuery();
                    baglanti.Close();

                    MessageBox.Show("Personel başarıyla silindi! (Trigger arka planda log tablosuna yazdı)");
                    PersonelListesiGetir(); // Tabloyu güncelliyoruz
                }
                else
                {
                    MessageBox.Show("Lütfen tablodan silmek istediğiniz bir personeli seçin!");
                }
            }
            catch (Exception ex)
            {
                baglanti.Close();
                MessageBox.Show("Silme hatası oluştu: " + ex.Message);
            }
        }

        private void btnAra_Click(object sender, EventArgs e)
        {
            try
            {
                baglanti.Open();
                // SQL'deki arama yapan Stored Procedure'ü çağırıyoruz
                SqlCommand komut = new SqlCommand("sp_PersonelAra", baglanti);
                komut.CommandType = CommandType.StoredProcedure;

                // Arama kutusuna (txtAra) yazdığın metni SQL'deki @Kelime parametresine gönderiyoruz
                komut.Parameters.AddWithValue("@Kelime", textAra.Text);

                SqlDataAdapter da = new SqlDataAdapter(komut);
                DataTable dt = new DataTable();
                da.Fill(dt);

                // GridView'ı temizleyip sadece arama sonuçlarını listeliyoruz
                dataGridView1.DataSource = dt;
                baglanti.Close();
            }
            catch (Exception ex)
            {
                baglanti.Close();
                MessageBox.Show("Arama hatası oluştu: " + ex.Message);
            }
        }
    }
}

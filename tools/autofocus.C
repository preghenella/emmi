void
autofocus(std::string filename)
{
  auto c = new TCanvas("c", "c", 800, 800);
  c->SetMargin(0.15, 0.15, 0.15, 0.15);
  auto g = new TGraphErrors(filename.c_str(), "%lg %lg %lg");
  g->SetTitle(";z (mm);laplace variance");
  g->SetMarkerStyle(20);
  g->SetMarkerSize(2);
  g->SetMarkerColor(kAzure-3);
  g->SetLineWidth(2);
  g->SetLineColor(kAzure-3);
  g->Draw("ap");
  c->Update();
  
  float ymax = 0.;
  int imax = 0.;
  for (int i = 0; i < g->GetN(); ++i)
    if (g->GetY()[i] > ymax) {
      imax = i;
      ymax = g->GetY()[i];
    }
  auto fgaus = (TF1 *)gROOT->GetFunction("gaus");
  g->Fit(fgaus, "0", "", g->GetX()[imax-3], g->GetX()[imax+3]);
  auto norm = fgaus->GetParameter(0);
  auto mean = fgaus->GetParameter(1);
  auto sigma = fgaus->GetParameter(2);
  fgaus->SetRange(mean - 2. * sigma, mean + 2. * sigma);
  fgaus->SetLineStyle(2);
  fgaus->SetLineColor(kAzure-3);
  fgaus->Draw("same");
  
  std::string outfilename = "autofocus.png";
  c->SaveAs(outfilename.c_str());
}
